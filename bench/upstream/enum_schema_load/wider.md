# Can a different mapping fix ESL1?

**Keep the documentation change.** A live mapping fixes boot and returns the right stored values for raw SQL binds.
But switching on the 8.2 defaults would silently change unrelated code, even for integer columns and even with a
healthy database. For example, `deep_merge` drops an existing entry. No design tested met both requirements.

Rails main [789de24219](https://github.com/rails/rails/commit/789de24219c651d2d425fbf6b7985708c5047858),
Ruby 4.1.0, 2027-01-01. The [fork experiment](https://github.com/thomasklemm/rails/commit/1830c4bf3295165bc7c418f6c8672ec35e9f0526)
is separate from the [held guide change](https://github.com/thomasklemm/rails/commit/0852cc86788880414bc15fc18e18242cd43bc255).

## What the mapping has to tell the caller

The [author of 54605](https://github.com/rails/rails/pull/54605) wanted the same bare Array declaration to work
on string and database enum columns. He [called out](https://github.com/rails/rails/pull/54605#discussion_r1985528717)
scopes, fixtures and uniqueness checks before the schema loads. In the [merged design](https://github.com/rails/rails/pull/54605#issuecomment-7893963085),
Rafael França moved the choice to schema load “so `defined_enums` stays the same and declaring an enum still doesn't
touch the database.” That protects the declaration, not a second class-body call like `roles.keys`. The API also
shows how to build SQL with the stored value. `where("role = ?", User.roles[:admin])` has no attribute type
with which to correct a guess. `where(role: :admin)` does.

With the same declaration and rows `member`, `admin`, [storage_probe.rb](storage_probe.rb) got these results on
both main and the experiment. Cells show **which row matched**, not just whether the SQL ran.

| Column | Bind `1` | Bind `"admin"` |
| --- | --- | --- |
| SQLite integer | admin | none |
| PostgreSQL integer | admin | invalid input |
| MySQL integer, mysql2 and Trilogy | admin | **member** |
| String and text on all three; PostgreSQL citext; MySQL enum | none | admin |
| PostgreSQL enum | invalid input | admin |

## Where the alternatives fail

Sizes below distinguish sketches from measured diffs. The [earlier probes](README.md) cover lazy Hash subclasses,
rescues, validators and the shared constant.

| Design | Code needed | Failure |
| --- | --- | --- |
| Always return positions, or always names. Leave storage to `EnumType`. | One change to `ColumnTypeMapping#for_model`. | Raw binds above. Changing `where` cannot fix a copied plain scalar used elsewhere. |
| Fill a real Hash in place. | One `replace` plus tracking every live copy by model and invalidating on schema changes. | `h` changed to `"admin"`, but `{ **h }` and an earlier `h[:admin]` both kept `1`. Frozen `h` raised `FrozenError`. Empty or nil entries would also escape. |
| Real Hash with deferred scalar objects. | Eight-line value class in [view_probe.rb](view_probe.rb) plus mapping construction. | `id_for_database` worked in SQLite SQL for both types. Even with `==`, `hash`, `eql?`, `to_str` and `to_int`, `{ value => :found }[actual]` returned nil. Neither String nor Integer pattern matched. |
| Load at declaration, after initialization, on first instance or from a cache. | Move the lookup or add a lifecycle hook. | Declaration would need the database. Later hooks miss a scalar or copy taken in the class body. A cache may not exist on first boot and cannot know a future table. |
| Declare storage explicitly. | A Hash declaration needs no Rails code. A `store:` option would select one of the same two fixed hashes. | Requires editing each model. The same abstract parent can have both kinds of children. Pinning one mapping cannot describe both. `attribute :role, :string` alone still raises `StatementInvalid` on main without the table. |
| Return a stand-in on lookup failure. | [38 added lines](pending_mapping.patch), before tests. | Still attempts a connection. Only processes that booted during an outage get the different `Hash ===` result. |
| Always return a live view for option-on Arrays. | Seven files, +156/−14 including 54 test lines. | The same Hash incompatibilities now affect **every** such model. Details below. |

## What the live view buys and costs

`roles` and each affected entry in `defined_enums` return a new frozen view. It reads keys, membership and size
from the declaration. It asks the receiving model for the current attribute type on value reads. No fallback on
errors. A concrete subclass chooses its own type. A value requested on a tableless abstract parent raises
`TableNotSpecified`, while key validation inherited from that parent works for both types. Hash declarations and
option-off mappings keep the old path.

The view's `to_hash` gives a frozen `HashWithIndifferentAccess` snapshot. Ruby's merge and splat ask for it, as does a new
enum declared from a view. Named SQL binds have two explicit checks because both SQL sanitization and bound
literals previously tested for a Hash. Marshal and YAML snapshot values instead of retaining a model reference.
The view itself retains its model class. Resetting the schema changes its values; reloading the class does not
retarget old references. Copies and resolved scalar values remain snapshots.

With a view saved **before** the table existed, [pending_probe.rb](pending_probe.rb) compared 55 operations after
creation. String: 45 matched, two raised differently. Integer: 46 matched, one raised differently. **Eight silent
differences on each**: `is_a?(Hash)`, `Hash ===`, `in Hash`, `case ... when Hash`, nested `deep_symbolize_keys`,
`deep_merge`, `with_indifferent_access` and `extract_options!`. `where(h)` rejected the view and `where(role: h)`
also differed for string columns. The common `where(role: :admin)` and `where("role = ?", h[:admin])` worked.

```ruby
{ roles: { "old" => 9 } }.deep_merge(roles: User.roles) # loses "old"
tag.div(data: User.roles) # one data attribute instead of data-member and data-admin
```

Active Job and MessagePack rejected the view. A Hash keyed by it lost the lookup after the column type changed.
`class_names` and `aria:` also changed output. Given a reporting table with `member` and `admin` columns,
`Summary.where(User.roles).count` returned 1 on main and raised `ArgumentError` on the branch.

**Do not follow the experiment's `to_hash` advice across settings.** With the option off, on main, or with a
Hash declaration, `to_hash` returns a mutable plain Hash with string keys. In [view_probe.rb](view_probe.rb),
`h = User.levels.to_hash` and then `where("level = ?", h[:high])` or `where("level = :high", h)` found zero
rows instead of one. Only the new view gave `h[:high] == 1`. The plain Hash behavior predates this branch;
the differing contract and migration advice are new. Both `dup` and `with_indifferent_access` preserved symbol
lookup in all these cases. The held docs candidate avoids the change by sharing labels between enum and validator.

The view also loses `is_a?(Enumerable)` and repeated calls no longer return the same object. Forwarding methods
does not make a Hash: `h.select { ... }` worked but `h.send(:select) { ... }` hit private `Kernel#select`.
The named-bind check couples sanitization to enums. In an isolated class including `active_record/sanitization`
with Active Support and `blank?` but without `require "active_record"`, `sanitize_sql_array([""])` changed from
`""` to `NameError` (missing `Enum`). The normal `ActiveRecord::Base` call worked on both heads.

## Review: keep for comparison only

Opus 5.6 (`TU-035P2wJ2NQ96ZbKrsONNOt`) and Astra (`TU-035P3BB0oHCxe7EqElgdLT`) both approved retaining
`1830c4bf32` as a fork experiment and rejected proposing it upstream. Neon suggested an explicit frozen mapping
in planning. Neither exact review attempt could start because the Gemini provider had no connected device;
Astra covered maintainability under the review fallback. No Neon approval. No PR or upstream post.

The earlier Opus review caught an application constant collision, missed named binds and a cached live model
reference. Reproduced and fixed those before the final review. Both reviewers flagged the migration advice above.
The public type break remains even if the conversion is fixed. Patching every Rails Hash check wouldn't address
Ruby pattern matching or application callers. The initializer on the experiment also leaves the deprecation
ambiguous: only storing positions on string-like columns is deprecated, not integer storage.

The extra view conversion raises `assert_valid_enum_definition_values` from 34.6 to 37.2 in flog. Sharing the
bind test moves `sanitize_sql_array` from 23.6 to 22.0 and `bound_sql_literal_for` from 21.6 to 19.9, adding a
4.1 helper. `for_model` drops from 4.3 to 1.3 but adds a view whose highest method is `each_key` at 5.4.
RuboCop Metrics reported no offenses on either version. These scores miss the cost of maintaining two different
collection types and a third, deserialized state.

## Reproducing the checks

Use `bundle exec ruby` with `BUNDLE_GEMFILE` pointing to the Rails checkout. Use disposable `enum_probe` databases
on local PostgreSQL and MySQL (port 3307). The probes create and drop tables and a PostgreSQL enum.

* `boot_probe.rb ADAPTER true` on SQLite, PostgreSQL 17 (`PS=0`, see [why](README.md)) and MySQL 8.4:
  both direct key readers failed on main with the server down or table absent. All seven bodies booted on the
  experiment and passed the later row checks for model and subclass. `false` output matched main byte for byte.
  `app_boot.rb keys 8.2 ok` and `down` booted with and without checked or unchecked cache dumps.
* `storage_probe.rb ADAPTER` on main, add `keep` on the branch. SQLite, PostgreSQL, mysql2 and Trilogy matched
  on stored values, typed queries, raw positional and named binds, `find_by_sql`, bulk insert, scopes, predicates
  and bang updates. The branch also passed with ZJIT. A premature fetch raised; the same frozen mappings read
  correctly after table creation and after switching tables twice.
* `view_probe.rb` on main, add `keep` on the branch. The class body ran without even a pool. Both retained views
  followed string → integer → string on one SQLite table with `reset_column_information`. The snapshots did not.
  Matched the `diff` lines for both settings, including extended Hash, Array and String subclasses, singleton and
  private methods, a duck type, mixed labels, mutation, frozen results and suspended iteration. No claim of full
  equivalence: the Hash contract itself differs.
* `ractor_probe.rb`, `pending_boot.rb` and `view_probe.rb keep`: retained keys, values and validation worked in a
  worker on file-backed SQLite. A cold value read with `:memory:` raised `Ractor::Dispatch::Error`; preloading
  the schema or using a file succeeded. Calling `User.roles` and `User.defined_enums` directly in the worker
  raised `RuntimeError` and `Ractor::IsolationError` respectively on **both** heads.
* The two boot/lazy tests failed against main (`TableNotSpecified`, schema already loaded). Full Active Record
  SQLite suite on the branch: 11,901 runs, 61 skips. Enum, sanitization, fixtures, uniqueness and applicable
  adapter enum tests: SQLite 369/1, PostgreSQL 395/0, mysql2 and Trilogy 380/2 each (runs/skips). Four Railties
  configuration tests. No failures or errors. `script/min-versions` enum and sanitization tests passed on both
  heads on SQLite 3.37.2 and 3.46.1, PostgreSQL 10.21 and MySQL 5.7.9. Did not run the Ruby floor, full server
  adapter suites or full Railties suite.
