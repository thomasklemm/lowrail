# Array enums load the schema in the class body (ESL1)

With `enum_array_uses_column_type` (on with the 8.2 defaults), `User.roles` looks up the column type, so
`validates :role, inclusion: { in: roles.keys }` needs the database and the table at boot. The keys don't depend on
the type, the values do. Rails main `789de24219`, Ruby 4.1.0, 2027-01-01. All output: [results.txt](results.txt).

**Result: documentation only.** No code change found keeps today's Hash exact. The [wider experiment](wider.md)
also changed the public mapping. It boots without a connection and preserves raw SQL, but Rails helpers silently
handle the result differently, even with the table present.

| Option | Boots without the table | Why not, or why |
| --- | --- | --- |
| Hash subclass that loads its values on the first method call | yes | 12 of 35 reads differ, 11 in Neon's stronger version. `{}.merge(h)`, `{ **h }`, `Hash[h]` and `plain == h` read the table in C and silently get placeholders. It can't be frozen or shareable before it loads |
| Proxy that isn't a Hash | yes | 6 of 35 reads differ, 3 in the stronger version: `case h when Hash`, `h in Hash`, `enum :role, h` |
| Positions when the schema can't be read | yes | A class body that reads a value keeps `1` for a string column: `WHERE (role = 1)` finds nothing, without an error |
| Plain Hash when the schema can be read, a stand-in only where main raises | yes | The closest design. Reads in C raise or are right later, but a stand-in kept past boot fails `Hash ===` without an error ([below](#a-stand-in-only-where-main-raises)) |
| New public labels reader | only after an edit | `roles.keys` still fails, so apps need the same note and edit, and Rails gets a new API and a possible name conflict |
| `in: -> { roles.keys }` | yes | Fails in an abstract parent (`TableNotSpecified`) and in another Ractor; `validators_on(:role)` shows a Proc |
| `validate: true` | yes | An unknown value no longer raises `ArgumentError` on assignment |
| **Shared constant, `%w[member admin].freeze`, for enum and validation** | yes | Same results as 8.1 in concrete models, subclasses and abstract parents. This is what the guide shows |

## A stand-in only where main raises

Idea from the coordinator, 2027-01-01: keep the plain Hash whenever the schema can be read. Only when the table or the
database isn't there, return an object that knows the names and looks the type up again for anything else.
[pending_mapping.patch](pending_mapping.patch) does this in 38 added lines (`Delegator`), without tests.
Output: [pending_results.txt](pending_results.txt).

What works:

* `roles.keys` boots with the database down, without the table and with or without a usable schema cache dump, on SQLite,
  PostgreSQL and MySQL. The existing enum tests pass on all three.
* All reads in C, such as `{}.merge(h)`, `{ **h }`, `Hash[h]` and `plain == h`, call `to_hash`: they raise the original
  error while the schema can't be read and are right afterwards. So does `roles.values`.
* Abstract parents with subclasses on a string and an integer column validate correctly.
* It asks `table_exists?` first and rescues only `ConnectionNotEstablished` and `NoDatabaseError`. An unknown adapter, a bad
  session variable and a statement timeout still raise. A wrong password or database name no longer stops the boot, as
  with 8.1, and raises at the first query. Rescuing `StatementInvalid` instead would hide SQL errors.

Why it isn't proposed:

* **It is silently wrong when the app keeps the mapping.** With `ROLES = roles` in a class body that ran without the table,
  and the table there later, `case ROLES when Hash then ROLES.keys else Array.wrap(ROLES).map(&:to_s) end` returns
  `["{\"member\" => ...}"]` instead of `["member", "admin"]`, and Rails' own `{ roles: ROLES }.deep_symbolize_keys` leaves the
  inner keys as strings. Only processes that booted during the outage do this, until they restart. Main refuses to
  boot there, and 8.1 is right.
* The gap can't be closed. Ruby decides `Hash ===` by the class, and reads a real Hash in C without asking it. A Hash
  whose stored keys raise on any use ([poison_probe.rb](poison_probe.rb)) still answers `plain == h` with false and is copied by `replace`.
* `enum :role, ROLES` and `where(ROLES)` raise a misleading `ArgumentError`, also once the table exists.
* The boot still asks the database. With a server that accepts connections and never answers, three models took 12 s at
  `connect_timeout: 2`, as on main; with 8.1 they take 0 s. So it removes the error and not the dependency.
* In another Ractor the names work, but reading a value failed in the probe (`Ractor::Dispatch::Error`, cause not looked into). With 8.1 it works.

Scripts, run with `bundle exec ruby` from a Rails checkout:

* `lazy_probe.rb`, `stronger_lazy_probe.rb` (written by Neon): the lazy designs against today's Hash.
* `fallback_probe.rb`: the positions fallback.
* `advice_probe.rb`, `ractor_probe.rb` (written by Astra): ways to validate the names against the 8.1 result.
* `boot_probe.rb ADAPTER true|false`: class bodies without a database, without a table, and after the table exists, on
  string, integer and native enum columns (SQLite, PostgreSQL 17, MySQL 8.4).
* `app_boot.rb BODY DEFAULTS ok|down [check|nocheck]`: a whole app. It boots from a schema cache dump only with
  `check_schema_cache_dump_version = false`.
* `pending_probe.rb`, `pending_boot.rb`: the stand-in against the plain Hash, and around a boot. They need the patch.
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
