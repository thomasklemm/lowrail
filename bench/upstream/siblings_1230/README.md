# Rails 8.1 against main, by kind of mistake

Each script calls the same ordinary code on 8-1-stable `67d2846e2d` (`stable`) and Rails main (`base`) and prints one line
per case. `compare.sh SCRIPT` runs one on both and prints the difference; with `EXTRA=CHECKOUT` it also runs a fix. The
scripts look for more mistakes of the kinds our merged Rails fixes corrected.

| Script | Kind of mistake | Result |
|---|---|---|
| `attached_tables.rb` | the batched SQLite schema readers miss a table | ATT1, held: tables of attached databases and `sqlite_master`. `attached_rebuild.rb` shows why the small fix is unsafe |
| `temporary_tables.rb` | the batched PostgreSQL schema readers miss a table | TPG1, held: temporary tables; the small fix would make schema dumps worse. `temporary_tables_alternative.rb` is the reviewer's tested start of a complete one. Recorded: `connection.insert` into one returns nil |
| `schema_readers.rb` | other names and types in the schema readers | nothing beyond ATT1 and TPG1 |
| `loaded_model.rb`, `reset_columns.rb`, `new_column.rb` | a macro or a column reset breaks records in use; `reset_layout.rb` moves the columns meanwhile, runs named rcm3 are the rebuilt fix | RCM1. Recorded: `dup` of such a record raises `KeyError` once a column was added |
| `partial_records.rb` | attributes missing from a `select` | nothing new |
| `associations.rb` | association rows and in-memory records, 2,964 cases | the join-table lists that TSD1 covers, and building through a new owner |
| `queries_and_defaults.rb`, `class_body.rb` | settings read too early or from the wrong class | `primary_key=` on an abstract class, deliberate and in the CHANGELOG |
| `times.rb` | time zones and gaps, 105,908 calls | half-hour and whole-day gaps, put down to a deliberate change, and `inspect` |
| `optional_frameworks.rb` | a framework used without the others | nothing new |
| `signatures.rb`, `compare_signatures.py` | changed method arguments | `signatures-narrowed.txt`. Not examined: `Relation#merge`, `mount`, `namespace`, `HashWithIndifferentAccess#fetch` |
| `frozen_defaults.rb` | settings that are frozen on main | deliberate |

Recorded, not built: `increment!` and `decrement!` with `touch:` raise `ReadonlyAttributeError` after updating the row
when `updated_at` is `attr_readonly`. 8.1 works.

Also recorded, not built (`recorded.rb`):

* RLC1's `reloaders.dup` shares its list on main, so adding to the copy or clearing the original changes both. On 8.1 it
  was an Array and the copy was separate. No code that copies the reloaders is known.
* `UploadedFile#open` raises `Errno::ENOENT` when the upload's file was unlinked, on 8.1 and main; reading it works. No
  ordinary upload is known to unlink its file before the request ends.
* `rescue_responses` for `SyntaxError`: `ExceptionWrapper#rescue_response?` looks up the display wrapper's class, so the
  error is still reported and `:rescuable` raises it. Same on 8.1; the closed PR named in SXR1 changed it.

Not searched: cache stores, helper names of routes, `render` with a component, integration tests with `as: :json`.

The largest runs (`times`, `associations`, full `signatures`) are in lowrail-data as `runs-20261230.tar.xz`.
