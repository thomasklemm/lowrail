# Rails 8.1 against main, by kind of mistake

Each script calls the same ordinary code on 8-1-stable `67d2846e2d` (`stable`) and Rails main (`base`) and prints one line
per case. `compare.sh SCRIPT` runs one on both and prints the difference; with `EXTRA=CHECKOUT` it also runs a fix. The
scripts look for more mistakes of the kinds our merged Rails fixes corrected.

| Script | Kind of mistake | Result |
|---|---|---|
| `attached_tables.rb` | the batched SQLite schema readers miss a table | ATT1: tables of attached databases and `sqlite_master`. `attached_rebuild.rb` shows why the small fix was unsafe; the complete one is in [schema_reader_fixes](../schema_reader_fixes/README.md) |
| `temporary_tables.rb` | the batched PostgreSQL schema readers miss a table | TPG1: temporary tables; the small fix would have made schema dumps worse. [schema_reader_fixes](../schema_reader_fixes/README.md) has the one that replaces it, and why a temporary table that hides a permanent one stays as on main. Recorded: `connection.insert` into one returns nil |
| `schema_readers.rb` | other names and types in the schema readers | nothing beyond ATT1 and TPG1 |
| `loaded_model.rb`, `reset_columns.rb`, `new_column.rb` | a macro or a column reset breaks records in use; `reset_layout.rb` moves the columns meanwhile, runs named rcm3 are the rebuilt fix | RCM1. `dup` of such a record is DCA1 |
| `stale_attributes.rb`, `dup_layouts.rb`, `dup_ignored_columns.rb`, `dup_moved_columns.rb`, `dup_cost.rb` | records that lack one of the model's attributes: 940 calls, and 1,920 uses of a copy | DCA1. Three earlier versions of the fix broke copies that `dup_moved_columns.rb`, `dup_ignored_columns.rb` and `dup_removed_columns.rb` show. See below for the rest |
| `readonly_timestamps.rb`, `readonly_touch_example.rb` | methods that touch an `attr_readonly` timestamp, 135 calls | IRT1: `increment!`, `decrement!` and counter caches with `touch`. `touch`, `update_columns`, `update_counters`, `touch_all` and `reset_counters` do the same on both |
| `copied_values.rb`, `copied_containers.rb`, `copy_then_use.rb`, `copy_cost.rb`, `dup_shared_values.rb` | values shared by a record and its copy: 1,728 cases by type, state and way of copying, 2,304 on PostgreSQL, 28 unusual hashes and arrays, and 171 uses of a copy | SNV1: `dup` of an unsaved record. Four earlier versions broke values that `copied_containers.rb` and `copied_yaml_default.rb` show. Copies of saved records are as on 8.1; `clone` and `becomes` share on purpose on both |
| `cached_records.rb` | records from Marshal after a column was added | nothing: 8.1 does the same with format 7.1 |
| `spawn_and_routes.rb` | arguments of `merge`, `mount`, `namespace` and `HashWithIndifferentAccess#fetch` | nothing to fix, see below |
| `partial_records.rb` | attributes missing from a `select` | nothing new |
| `associations.rb` | association rows and in-memory records, 2,964 cases | the join-table lists that TSD1 covers, and building through a new owner |
| `queries_and_defaults.rb`, `class_body.rb` | settings read too early or from the wrong class | `primary_key=` on an abstract class, deliberate and in the CHANGELOG |
| `times.rb` | time zones and gaps, 105,908 calls | half-hour and whole-day gaps, put down to a deliberate change, and `inspect` |
| `optional_frameworks.rb` | a framework used without the others | nothing new |
| `signatures.rb`, `compare_signatures.py` | changed method arguments | `signatures-narrowed.txt`. The rest is in `spawn_and_routes.rb` |
| `frozen_defaults.rb` | settings that are frozen on main | deliberate |

Changed on purpose, so not fixed (rails 58214, 60573, 59535):

* `Relation#merge` raises `ArgumentError` for extra arguments, which 8.1 ignored. In the CHANGELOG.
* `mount` and `namespace` raise for an options Hash passed by position, which 8.1 deprecated. In the CHANGELOG.
  `namespace(:a, :b)` raises too; 8.1 ignored the second name.
* `HashWithIndifferentAccess#fetch` only words the error for a wrong number of arguments differently. Our change.

Recorded, not built, on main 903bb50d2a (31 December):

* A record that lacks a new column has no methods for it until another record is instantiated: `user.role` raises
  `NoMethodError`, 8.1 gave nil. 58469 removed `method_missing` on purpose.
* `dup` of an unsaved record that lacks a new column still lacks it, so `copy.role = "x"` raises. 8.1 accepts it.
* A generated reader can return another column's value. It needs `ignored_columns` or `only_columns` to change at runtime
  after the methods were generated, and a record loaded meanwhile with an SQL alias (`dup_ignored_columns.rb`): `user.age`
  returns the alias, `user[:age]` is right. 8.1 gives nil. The setters reload the schema without expiring the methods, as
  `reset_column_information` does. Expiring them there worked in a reviewer's process but has not been tested further.
* Records from a Marshal dump in the 6.1 format, found by a reviewer with edited 8.1 dumps, not dumps of a real old app: `dup`
  of a partial `select` reads the wrong column, and `dup` of a record that was created and then saved raises
  `NoMethodError` for `transform_row`. 8.1 is right in both. DCA1 doesn't change them.
* SNV1 leaves one case: a mutable object of another class inside an attribute, such as a Struct with a list from a coder, still
  shares its state with the copy of an unsaved record. 8.1 keeps it apart when the type rebuilds it. The other way round,
  SNV1 also separates nested values of untyped attributes, which 8.1 shares.
  A mutable array placed under two JSON keys stays one array in the copy, as in the original and on main; 8.1 splits it.
  Accepted, and Astra's open objection: a YAML default that uses one array as hash key and value, or whose repeated array was
  frozen after reading, looks changed in an untouched copy and is inserted explicitly, with an equal value.
  Accepted: `dup` of a read value nested hundreds of levels deep can raise `SystemStackError` inside a Fiber, which
  only YAML and untyped attributes allow, and a nested Hash or Array subclass whose own `dup` raises or returns a frozen object makes it raise too.
* An unsaved record that went through Marshal, then `dup`: the copy has no changes, so with partial inserts, the default
  before 7.0, saving it leaves the values out without an error (`copied_after_marshal.rb`). 8.1 saves them. The record that
  came from Marshal has no changes on either version. Not SNV1's doing; found by a reviewer.
* Elements of PostgreSQL `point[]`, `uuid[]` and timestamp arrays are shared by a record and its copy on 8.1 and main. Found
  by a reviewer, not run again here.
* DCA1 leaves one case: when `ignored_columns` is swapped for other columns without a reset, the reader of a newly ignored
  column can return another column in the copy. 8.1 gives nil.
* `becomes` with the record's own class returns a clone without the new attribute; 8.1 added its default. cc22e2c3ca, an
  optimization.
* `increment!` with a readonly `lock_version`, or one left out of the `select`, raises after updating the row. Same on 8.1.

Also recorded, not built (`recorded.rb`):

* RLC1's `reloaders.dup` shares its list on main, so adding to the copy or clearing the original changes both. On 8.1 it
  was an Array and the copy was separate. No code that copies the reloaders is known.
* `UploadedFile#open` raises `Errno::ENOENT` when the upload's file was unlinked, on 8.1 and main; reading it works. No
  ordinary upload is known to unlink its file before the request ends.
* `rescue_responses` for `SyntaxError`: `ExceptionWrapper#rescue_response?` looks up the display wrapper's class, so the
  error is still reported and `:rescuable` raises it. Same on 8.1; the closed PR named in SXR1 changed it.

Not searched: cache stores, helper names of routes, `render` with a component, integration tests with `as: :json`.

The largest runs (`times`, `associations`, full `signatures`) are in lowrail-data as `runs-20261230.tar.xz`, and the runs of
DCA1 and IRT1 with their versions as `runs-20261231.tar.xz`. SNV1's are `runs-20261231-snv1.tar.xz`.
