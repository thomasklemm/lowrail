# Fixes for ATT1 and TPG1

Two Rails 8.2 regressions in the batched schema readers, built on Rails main 789de24219 and compared with 8-1-stable
d31144c865 on Ruby 4.1.0, SQLite 3.53.1, PostgreSQL 17.12 and MariaDB 11.8.10. They replace the small fixes held on
2026-12-30 ([siblings_1230](../siblings_1230/README.md)). Raw outputs are in lowrail-data: `raw-2027-01-01.tar.xz`, and
`raw-pg-2027-01-01.tar.xz` for the PostgreSQL head 85abfdf880.

## ATT1, SQLite

Names missing from the main and temporary databases are looked up in the attached ones, and each index is read from the
database of its table. Reading the tables makes the altering methods reach them, and this is what makes the fix larger than
the readers:

| Case | Main | Without the extra code |
|---|---|---|
| `change_column_default` on an attached table | raises | moves the table to main (8.1 does too) |
| `remove_index` on an attached table, same index name in main | raises | drops the index of the other table |
| `rename_table`, `rename_column` with an index Rails named | renames, raises | raises after renaming |

So the rebuild asks SQLite which database holds the table and refuses an attached one, `remove_index` names the database,
and renaming an attached table keeps its index names.

Costs with 2,000 tables (`sqlite_cost.rb`, no A/A control, so only rough): `indexes` of one table 2.3 ms before and 9 to 10 ms
after, `columns` of one table 1.1 and 1.5 to 1.7 ms, a schema dump 540 to 555 and 630 to 655 ms. Renames without an index and
`remove_index` by name take one more query.

Left alone: `indexes` raises while the schema has a table named `pragma_index_info`. On main it does that once any index exists.

## TPG1, PostgreSQL: held

No head is safe to open. Connections share the schema cache, and inserts and models use the keys in it. Each version let something of
a temporary table reach the cache, a dump or an altering method in some case:

| Head | What found the temporary table | What went wrong |
|---|---|---|
| 32d8d50176 | all readers | schema and cache dumps described the temporary table |
| 3d9ecd7b9a | all readers, switched off in dumps by a flag on the connection | a nested dump cleared the flag, the Ractor proxy ignored it, and `rename_table` and `remove_index` looked at the wrong table |
| 0839301fc0 | `columns` and `primary_key` of a single table | `connection.insert` into the permanent table on another connection returned 99, the value of another column, instead of the ID 1 (`pg_shared_cache_id.rb`) |
| d4217bfb35 | the same, but cached keys came from the permanent table | `update!` changed the wrong permanent row after the temporary table was dropped (`pg_wrong_row.rb`) |
| 856b615165 | all readers except `columns`, permanent tables first | `remove_index` and `rename_table` reached an index of another table with a similar name (`pg_same_names.rb`) |
| 85abfdf880 | `primary_key` only, permanent tables first | readers took twice as long with 300 schemas on the path, and the case below |
| 5daa12725b | the same, without the slowdown | the case below |

**The case that stops it** (`pg_one_connection.rb`) needs one connection. The cache knows the names of all tables. A transaction sets
another search path with `SET LOCAL`, creates a temporary table with the name of a permanent one and inserts into it. The cache keeps the
temporary key `code`. Afterwards `update!` of one of three permanent records changes all three. Main caches nil and raises; 8.1 changes
the right row. `pg_tenants.rb` shows the same between connections with different search paths.

What is left to gain is small. 5daa12725b fixes `connection.primary_key` for a temporary table that hides nothing. Models and inserts
stay as on main, and outside the cache Rails itself calls it once, in an Active Storage migration. A safe version needs the cache to go on
reading keys as main does. Astra tried an adapter method for that, `primary_key_for_schema_cache`, in memory. It is new surface for every
adapter and the Ractor proxy, so it was not built.

## Scripts

`sqlite_attached.rb`, `pg_alter.rb` and `temporary_tables.rb` print every reader and altering method, one line per call. The others
each show one topic: `sqlite_attached_alter.rb`, `sqlite_two_attached.rb`, `sqlite_remove_index.rb`, `sqlite_rename.rb`,
`sqlite_locks.rb`, `pg_dump.rb`, `pg_nested_dump.rb`, `pg_proxy.rb`, `pg_path.rb`,
`pg_shared_cache.rb`, `pg_shared_cache_id.rb`, `pg_wrong_row.rb`, `pg_same_names.rb`, `pg_tenants.rb`, `pg_one_connection.rb`,
`sqlite_icu.rb` (needs SQLite's ICU extension as `icu.so`). `sqlite_cost.rb` and `pg_cost.rb` time single reads.
`pg_nested_dump.rb` and `pg_proxy.rb` take `base` or `tpg` as argument and need an empty database `review_astra_base` or
`review_astra_tpg`.

## Found on the way, not built

* **The batched PostgreSQL readers are slow with many schemas on the search path, and one line fixes it** (`pg_sort_key.rb`).
  `resolved_tables` sorts by `array_position(current_schemas(false), n.nspname)` and computes `current_schemas` for every row. With
  `(SELECT current_schemas(false))` it runs once. On main, with 300 schemas on the path, reading 50 tables takes 386 to 393 ms before and
  57 ms after for `indexes`, and 430 and 100 ms for `primary_keys`; with one schema nothing changes. Two alternating runs, no kept A/A run.
* **MySQL and MariaDB have the same regression.** On main, a temporary table has no indexes in the readers, and one that hides a
  permanent table is read as the permanent one, so `create!` raises `UnknownAttributeError` and `remove_index` raises. 8.1 is right
  (`mysql_temporary.rb`, MariaDB with mysql2 and trilogy). The batched readers ask `information_schema`, which doesn't list these
  tables. Not tried on MySQL itself.
* `connection.insert` into a temporary PostgreSQL table returns nil on main and the id on 8.1.
  `primary_key_for_insert` reads the schema cache since 56727, which skips tables that `data_source_exists?` doesn't find.
* Changing a column of a temporary SQLite table moves it to the main database, on 8.1 as well (`sqlite_temporary_rebuild.rb`).
