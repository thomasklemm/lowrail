# Array enums load the schema in the class body (ESL1)

With `enum_array_uses_column_type` (on with the 8.2 defaults), `User.roles` looks up the column type, so
`validates :role, inclusion: { in: roles.keys }` needs the database and the table at boot. The keys don't depend on
the type, the values do. Rails main `789de24219`, Ruby 4.1.0, 2027-01-01. All output: [results.txt](results.txt).

**Result: documentation only.** No small code change keeps today's Hash exact.

| Option | Boots without the table | Why not, or why |
| --- | --- | --- |
| Hash subclass that loads its values on the first method call | yes | 12 of 35 reads differ, 11 in Neon's stronger version. `{}.merge(h)`, `{ **h }`, `Hash[h]` and `plain == h` read the table in C and silently get placeholders. It can't be frozen or shareable before it loads |
| Proxy that isn't a Hash | yes | 6 of 35 reads differ, 3 in the stronger version: `case h when Hash`, `h in Hash`, `enum :role, h` |
| Positions when the schema can't be read | yes | A class body that reads a value keeps `1` for a string column: `WHERE (role = 1)` finds nothing, without an error |
| New public labels reader | only after an edit | `roles.keys` still fails, so apps need the same note and edit, and Rails gets a new API and a possible name conflict |
| `in: -> { roles.keys }` | yes | Fails in an abstract parent (`TableNotSpecified`) and in another Ractor; `validators_on(:role)` shows a Proc |
| `validate: true` | yes | An unknown value no longer raises `ArgumentError` on assignment |
| **Shared constant, `%w[member admin].freeze`, for enum and validation** | yes | Same results as 8.1 in concrete models, subclasses and abstract parents. This is what the guide shows |

Scripts, run with `bundle exec ruby` from a Rails checkout:

* `lazy_probe.rb`, `stronger_lazy_probe.rb` (written by Neon): the lazy designs against today's Hash.
* `fallback_probe.rb`: the positions fallback.
* `advice_probe.rb`, `ractor_probe.rb` (written by Astra): ways to validate the names against the 8.1 result.
* `boot_probe.rb ADAPTER true|false`: class bodies without a database, without a table, and after the table exists, on
  string, integer and native enum columns (SQLite, PostgreSQL 17, MySQL 8.4).
* `app_boot.rb BODY DEFAULTS ok|down [check|nocheck]`: a whole app. It boots from a schema cache dump only with
  `check_schema_cache_dump_version = false`.
* `callers.py`, [callers.txt](callers.txt): public models that read the mapping in a validation. A regex over GitHub
  code search results, forks included, so an indication and not a count of apps. Column types weren't checked.

`boot_probe.rb` ran on PostgreSQL with `PS=0`. It changes the type of one column on a live connection, and with prepared
statements PostgreSQL then reuses a statement planned for the old type (`integer = text`). Clearing the statement cache
between rounds removes the error, so it comes from the probe and not from enums.

With the option off, `boot_probe.rb` shows `RuntimeError` or `StatementInvalid` on string and native enum columns. That is
the old behaviour the option fixes: positions are stored and don't read back.

Limits: with `unshareable_proc_action = :raise` and no `frozen_string_literal`, the scopes of an enum declared with `%w`
raise, constant or not, because the strings aren't frozen. A model that reads another model's enum can't share the
constant easily and needs a lambda.
