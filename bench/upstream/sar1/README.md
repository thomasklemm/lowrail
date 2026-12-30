# SAR1: `store_accessor` on a loaded model removes the attribute methods of existing records

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 28ace142f (fork branch
`store-accessor-keeps-attribute-methods-3`),
2026-12-29. Found by Forem's suite in the [app-suite round](../../../docs/upstream/app-suites-2026-12-29.md): 37 failures under both
seeds and 2 under one.
Forem's `Profile` calls `store_accessor` at runtime for the profile fields kept in its database.

**Cause:** a694d7683 (rails/rails 60769, "Apply `normalizes` to store accessors", merged 2026-12-23) registers the keys
like attributes, so a call on a loaded model undefines its attribute methods. A record loaded before the call loses them
until the model generates them again, for example on the next `new`. Reading a column still works through
`method_missing`; an override that calls `super` raises `NoMethodError`, `method(:name)` raises `NameError`, and a
`method_missing` of the app is called for a column.

Two earlier commits are underneath: e877f4b3e (rails/rails 58449) undefines the methods, and 4d2b531e8 (rails/rails 58469)
removed the code that recovered from it. Since those, a late `attribute` call has the same effect. We found no later
commit, issue or pull request that covers it.

Repros: [store_accessor_on_loaded_model.rb](../app_suites/store_accessor_on_loaded_model.rb) and
[store_accessor_reset_checks.rb](../app_suites/store_accessor_reset_checks.rb).

**Fix:** Active Record undefines the attribute methods when an attribute is declared, no longer whenever the attributes are
recomputed, which an accessor causes too. The schema is still reloaded for an accessor, so the checks for `normalizes` and
`encrypts` run.

**Rejected versions:**

* Only deleting the reset. `encrypts` on a column whose name a later accessor shares then no longer raises, and the value is
  stored in plaintext.
* 00200a14d stopped the reset in Active Model and reloaded the schema in Active Record. A plain Active Model class then no
  longer recomputed its attributes after `register_accessor_types`.
* 3cba83c60 undefined the methods before it recorded the declaration. A reader thread in between generated them again without
  the new attribute, and later records lacked its methods ([race.rb](race.rb)).

## Results

| Ruby 4.1.0 unless noted | main | fix |
| --- | --- | --- |
| Active Record on SQLite, all tests | 11,198 runs, 4 errors | 11,200 runs, the same 4 errors |
| Active Record on PostgreSQL, all tests | not run | 12,686 runs, 0 failures |
| Active Model, all tests | 1,335 runs, 0 failures | 1,335 runs, 0 failures |
| The 13 Forem spec files it breaks, system specs left out, 166 examples (Ruby 3.3.13) | 33 failures | 0 |
| The two repros (Ruby 4.0.10) | differ from 8.1 | the first matches 8.1; the second keeps main's checks |

The four errors are dump tests that need the `sqlite3` program, which this machine lacks.

## Not covered

* A runtime `attribute` or `has_delegated_json` call still undefines the methods.
* `normalizes` on a key that shadows a column raises, before and after the model is loaded. 60769 intends that.
* The schema cache changed under a loaded model and nobody called `reset_column_information`: a later `store_accessor` reloads
  the columns but keeps the old methods. An override of a new column that calls `super` raises, and a removed column reads as
  `nil`. Main generates the methods again; 8.1 keeps the old schema.
* A loaded child class has its own attribute with the name of an accessor its parent adds later: the child's method wins and
  writes where 8.1 does, a virtual attribute that isn't saved, so a `normalizes` on the parent's accessor doesn't run. On main
  the value goes into the JSON column, normalized. The fix does that too once the child's methods are generated after the
  accessor, for example after `reset_column_information`.
* With `validate_column_size`, each `store_accessor` on a loaded model with encrypted columns adds another length validator
  since a694d7683, so an error repeats. A runtime `attribute` does that on 8.1 already. The fix doesn't change it.
* A runtime `attribute` while other threads create records can leave the new attribute without methods. Neon saw it in 2 of 6
  runs of 500 calls on main and 1 of 6 with the fix; ours didn't hit it. With a `default:`, the fix
  undefines the methods twice and main once, which widens that window slightly. 8.1 never adds the methods in that case.

## Review

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) approved 28ace142f, on Ruby 4.0.7 and SQLite, and found the flaws in the first
and third rejected versions. Neon approved it too, on Ruby 4.0.10 and SQLite, and found the flaw in the second and the last
four points above. Neither ran the full suites; we did.
