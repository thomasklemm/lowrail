# Fixes for ATT1 and TPG1

Two Rails 8.2 regressions in the batched schema readers, built on Rails main 789de24219 and compared with 8-1-stable
d31144c865 on Ruby 4.1.0, SQLite 3.53.1, PostgreSQL 17.12 and MariaDB 11.8.10. They replace the small fixes held on
2026-12-30 ([siblings_1230](../siblings_1230/README.md)). Raw outputs are in lowrail-data: `raw-2027-01-01.tar.xz`, and
`raw-pg-2027-01-01.tar.xz` for the final PostgreSQL head.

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

## TPG1, PostgreSQL

`primary_key` of a temporary table is right again, as on 8.1, and `pg_temp.name` works. Only this reader changed: it also searches
the implicit schemas, after the others. Everything else gives the same as on main (dumps, the schema cache, search paths, lists,
altering methods), except that `primary_key` finds catalog tables such as `pg_class` again.

**Not fixed: a temporary table that hides a permanent one.** Unqualified names mean the permanent one, as on main; 8.1 read the
columns and the key of the temporary one. Four wider heads each gave a wrong answer somewhere:

| Head | What found the temporary table | What went wrong |
|---|---|---|
| 3d9ecd7b9a | all readers, switched off in dumps by a flag on the connection | a nested dump cleared the flag, the Ractor proxy ignored it, and `rename_table` and `remove_index` looked at the wrong table |
| 0839301fc0 | `columns` and `primary_key` of a single table | `connection.insert` into the permanent table on another connection returned 99, the value of another column, instead of the ID 1 (`pg_shared_cache_id.rb`) |
| d4217bfb35 | the same, but cached keys came from the permanent table | `update!` changed the wrong permanent row after the temporary table was dropped (`pg_wrong_row.rb`) |
| 856b615165 | all readers except `columns`, permanent tables first | `remove_index` and `rename_table` reached an index of another table with a similar name (`pg_same_names.rb`) |

The second and third come from the schema cache, which connections share. Main and 8.1 return the right ID; in the third case main
updates the right row and 8.1 raises. Following a hiding table safely needs a cache that knows which tables belong to one session.
That is too much for how rarely this happens.

## Scripts

`sqlite_attached.rb`, `pg_alter.rb` and `temporary_tables.rb` print every reader and altering method, one line per call. The others
each show one topic: `sqlite_attached_alter.rb`, `sqlite_two_attached.rb`, `sqlite_remove_index.rb`, `sqlite_rename.rb`,
`sqlite_locks.rb`, `pg_dump.rb`, `pg_nested_dump.rb`, `pg_proxy.rb`, `pg_path.rb`,
`pg_shared_cache.rb`, `pg_shared_cache_id.rb`, `pg_wrong_row.rb`, `pg_same_names.rb`, `sqlite_icu.rb` (needs SQLite's ICU extension as
`icu.so`). `sqlite_cost.rb` and `pg_cost.rb` time single reads.
`pg_nested_dump.rb` and `pg_proxy.rb` take `base` or `tpg` as argument and need an empty database `review_astra_base` or
`review_astra_tpg`.

## Found on the way, not built

* **MySQL and MariaDB have the same regression.** On main, a temporary table has no indexes in the readers, and one that hides a
  permanent table is read as the permanent one, so `create!` raises `UnknownAttributeError` and `remove_index` raises. 8.1 is right
  (`mysql_temporary.rb`, MariaDB with mysql2 and trilogy). The batched readers ask `information_schema`, which doesn't list these
  tables. Not tried on MySQL itself.
* `connection.insert` into a temporary PostgreSQL table still returns nil with TPG1, as on main, and the id on 8.1.
  `primary_key_for_insert` reads the schema cache since 56727, which skips tables that `data_source_exists?` doesn't find.
* Changing a column of a temporary SQLite table moves it to the main database, on 8.1 as well (`sqlite_temporary_rebuild.rb`).
