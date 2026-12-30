# OP9: `define_attribute_method` before the table exists

Rails main 164bb7cc93, 8-1-stable db792e9640, fix 7098b890b4 (fork branch
`define-attribute-method-before-schema-4`), 2026-12-30. Found by OpenProject in the [app-suite round](../../../docs/upstream/app-suites-2026-12-29.md).

**Cause:** d74214f745, part of rails/rails 59141. Generated methods read an attribute by its position ("slot"), so
`define_attribute_method` looks the slot up, which loads the schema. That raises `StatementInvalid` without a table and
`TableNotSpecified` in an abstract class without one. The commit's parent 8c3eac10f9 and 8.1 define the methods. Requiring the slot was
deliberate: the commit message names `define_attribute_method` before the schema is loaded. It doesn't mention that this
raises without a table. Main can define accessors by name since then, so a missing slot no longer has to load the schema.
Repro: [define_attribute_method_without_table.rb](../app_suites/define_attribute_method_without_table.rb).

**Fix:** the reader, the writer and the other methods look up the slot only if the schema is loaded, and are defined by name
otherwise.

**Rejected version:** 8cbc2c8f66 checked twice whether the schema was loaded. If another thread loaded it in between, a valid
name raised `ArgumentError`. [race.rb](race.rb) pauses at each check; the fix passes at all 21.

**Unknown names.** Defining a reader for one raises `ArgumentError` once the schema is loaded, as on main. Before that:

* No table, or an abstract class: the methods are defined, as on 8.1.
* The table exists and the primary key is inferred: still `ArgumentError`, because finding the key loads the schema.
* The table exists and the class sets or inherits a `primary_key` (nil included): the methods are defined, as on 8.1; main raises. The
  reader returns nil on a new record and the writer raises `MissingAttributeError`.

A name accepted early is not checked later, not even if it is defined again once the schema is loaded.

**Other difference from main:** after `reset_column_information`, on a model with an explicit primary key,
`define_attribute_method` defines the methods by name, where main defines them by slot. They return the same values.

**Limits**, found in review:

* If the database itself is missing, a model with an inferred primary key still raises `NoDatabaseError`, as on 8.1.
  OpenProject avoids that with its null database adapter.
* A late `attribute` on an abstract class removes the methods it defined early once a subclass has been used, so a `super` in the
  abstract class raises `NoMethodError`. 8.1 keeps them; main raises when the class is defined.
* If another thread changes the model's table while its methods are defined, the schema is loaded again, as on main.

**A separate regression, RDO1, recorded without a fix (decided 2026-12-30), confirmed by Astra:** if a class calls `define_attribute_method :title` and then `attr_readonly :title`,
assigning `title` on a saved record no longer raises `ReadonlyAttributeError`; the new value is dropped on save. 8.1 raises. It comes
from 0f6c0a05e2 (rails/rails 59191), whose parent 1d11045254 raises, and happens on main without this fix. Repro:
[readonly.rb](readonly.rb). On main it needs an existing table; with the fix it also happens where main raised earlier.

**Not changed:** a late `attribute` on a loaded model breaks `super` and aliases of its existing records, as on main.
rails/rails 61198 fixes that.

## Results

[early.rb](early.rb), Ruby 4.1.0, SQLite ([runs](runs)): methods defined early, then used after the table is created, after another
attribute or type is declared, through an alias or an override, in single table inheritance, under an abstract parent whose
subclasses have different column orders, in a subclass with its own table, and after a column moved. The fix differs from
8.1 only in the deliberate `ArgumentError`. With rails/rails 61198 (open, the same file) merged, the output is the same.

An ordinary model has 79 generated methods by slot and none by name, on main and with the fix. One attribute defined early
gets its 21 methods by name on both.

| Tests on SQLite | main | fix | fix with 61198 |
| --- | --- | --- | --- |
| attribute methods (aliases included), attributes, dirty, enum, store, inheritance | 613 runs, 0 failures | 615, 0 | 617, 0 |

All Active Record tests on the fix: SQLite 11,245 runs, 0 failures and the 4 errors of tests that need the `sqlite3` program;
PostgreSQL 12,733 runs, 0 failures. The coordinator ran the attribute, dirty, enum, store, inheritance and readonly tests on Trilogy
with MariaDB on d9cb6f1baa, the same tree: 627 runs, 0 failures, 4 skips. MySQL itself was not run.

Undoing the reader, the writer or the proxy part fails both new tests; dropping the `ArgumentError` fails the existing one.

OpenProject creates and migrates its database with these changes applied as a shim, not with the branch itself.
