# HMT1: a `has_many :through` stays empty after an empty read on a new owner

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 41345cb429 (fork branch `has-many-through-empty-read-3`, a follow-up on
124d3465de, the first head of rails/rails 61165), 2026-12-29. Found by Spree's suite in the [app-suite round](../../../docs/upstream/app-suites.md).

**Cause:** 66a63fcd9 (rails/rails 60877, merged 2026-12-26) reads a new owner's `has_many :through` from the records in
memory. `size`, `empty?`, `any?`, `include?` and the ids reader load the association to do that. When it is empty it
stays marked as loaded, so the first read after the save returns nothing. Its parent 7044c2890 behaves like 8.1.
`has_and_belongs_to_many` is affected too; an association with a scope anywhere in its chain is not.
Repro: [through_loaded_on_new_record.rb](../app_suites/through_loaded_on_new_record.rb).

**Fix:** `records_in_memory` returns the records without marking the association as loaded, and `records` is the load followed by it. `size`, `empty?`, `include?` and
the ids reader of an empty association use it. Reading through a new record takes its collections and plain `has_one` from
their targets instead of loading them. `records`, and with it `to_a`, `each`, `map` and `length`, keeps the load.

**Rejected versions**, all by the review:

* 169dfdc5b0 (never pushed) moved `@loaded = false` above the early return. `to_a` then queried again after the save, so
  a strict-loading owner raised where 8.1 returns `[]`.
* 7ae5916c55 never marked the collection, not even one with built records. A strict-loading owner raised on `to_a` after
  `build`, an ids read and `save!`. With an `after_create` that reads the collection, a built and saved record lost its
  join row. A `to_a` before a through record was built returned `[]` after the save.
* cf4f72566 (also pushed as 262ae05ad, the same tree) never kept an empty association loaded. A `to_a` before `build` lost
  the join row in the same `after_create` case, a strict-loading owner raised again, and a cleared foreign key still
  returned the old source record.
* 8c2325c9ef left the association loaded when `size`, `empty?`, `include?` or the ids reader found a record built on the
  join model after an empty `to_a`, so `to_a` was empty after the save, as on 8.1 but not on main.

124d3465de was approved but incomplete: it left the association loaded after `build` and `size`, `empty?` or `include?`,
and left `post.comments` and a `has_one` of a new through record loaded. [loads.rb](loads.rb) has all these cases.

## Results

| | main | fix |
| --- | --- | --- |
| Active Record on SQLite, all tests | 11,198 runs, 4 errors | 11,205 runs, the same 4 errors |
| Active Record on PostgreSQL, all tests | not run | 12,691 runs, 0 failures, 0 errors |
| Association, autosave, nested-attributes, calculation and strict-loading tests, MariaDB 11.8 with Trilogy | not run | 2,857 runs, 0 failures |
| Spree `category_spec.rb`, 22 examples | 2 failures | 0 |

The four errors are dump tests that need the `sqlite3` program, which this machine lacks.

Each part of the fix has a test that fails without it. Rails tests ran on Ruby 4.1.0, Spree on 4.0.10. The probes ran on
SQLite only. Not run: MySQL itself and the `mysql2` gem, which crashes on main here too.

[side_effects.rb](side_effects.rb) checks strict loading and which other associations a read leaves loaded. The fix gives
8.1's output except on the five `badge_tags` lines, where it matches main (below).

[break.rb](break.rb) runs 651 cases: reads before the save and inside its callbacks, `<<`, `build`, `=` and `delete`
around them, nested associations and `has_and_belongs_to_many`. 166 differ from 8.1 on main and 38 with the fix, each of
them as on main ([runs](runs)):

| Cases | Difference from 8.1 that remains |
| --- | --- |
| 34 | `pluck` still marks the association as loaded: cdbac993d, below |
| 4 | `to_a` and `first` see records built through the join model: the purpose of rails/rails 60877 |

## Also from 66a63fcd9, fixed separately: HMT2 and HMT3

HMT2 was split on 2026-12-30. It now has only the stale associations, the first two cases below: 45c6584cf (fork branch
`has-many-through-stale-belongs-to-2`, one commit on 41345cb429). HMT3, held, has the third, the preset id. Only the
preset-id cases differ from 54ed8a29f, and they are as on main again (`runs/*.hmt2-split.txt`). Only a strict-loading join
record with a changed key raises, not a cleared key or a strict-loading owner
([strict_which_record.rb](strict_which_record.rb)). Rails tests on the same tree: all of Active Record on SQLite, 11,209 runs,
with the same 4 errors; all of it on PostgreSQL, 12,695 runs, 0 failures; the MariaDB selection below, 2,719 runs, 0 failures.
The rest of this section is about 54ed8a29f, the commit before the split.

[stale_keys.rb](stale_keys.rb) has three more differences from 8.1, found by Neon's review. The parent 7044c2890 behaves like
8.1. No app hits them.

* A built join record whose polymorphic type was cleared makes the association raise `NoMethodError`.
* Through a `belongs_to` whose key was cleared, the association still returns the old record's rows.
* Through a new record that already has an id, the association runs a query, hides rows inserted after the save, and raises
  under strict loading.

54ed8a29f (fork branch `has-many-through-stale-keys-5`, one commit on 41345cb429) gives 8.1's output for all three
([runs](runs)). It calls the reader of a stale association first, which reloads it, and reads the associations of a new
record from memory even when it has a key, unless they use a custom `primary_key:` or go through another association.
[stale_keys_nested.rb](stale_keys_nested.rb) covers the nested case: a nested association that has only a foreign key is
still queried, as on main. Astra and Neon approved this head, on SQLite.

Rails tests on 54ed8a29f: all of Active Record on SQLite, 11,211 runs, with the same 4 errors; all of Active Record on
PostgreSQL, 12,697 runs, 0 failures; association, autosave, nested-attributes, calculation and strict-loading tests on
MariaDB 11.8 with Trilogy, 2,721 runs, 0 failures.

Rejected versions:

* dd6186d1b read nested associations from memory too and so skipped a real foreign key.
* 81272a26e, approved by Astra, kept the cached scope. With a default scope or inside `scoping`, `reader.person` returned the
  old person after `person_id` changed, where 8.1 and main return the new one. Neon found it;
  [stale_scope.rb](stale_scope.rb) shows it.
* bbb18f61b read a custom `primary_key:` from memory too. Rows already stored under it stayed hidden even after the save, where
  main returns them; Astra found it, and [custom_key.rb](custom_key.rb) shows it. It also left a collection held in a
  variable with its old cached scope, so `to_a` and `count` disagreed (Neon).

Left as on main: after `comment.people.to_a` and `comment.post = nil`, `comment.person_ids` keeps the old people. Rows
already stored under a preset id are not read before the save, as on 8.1; main reads them. Several changed keys load one query
each on the first read, as on main.

New with 54ed8a29f: when the join record is strict-loading and its key changed, reading the outer association raises
`StrictLoadingViolationError`, also in a `before_save`. Main queries, and 8.1 returns nothing. Reading the `belongs_to` itself
raises on all of them ([strict_changed_key.rb](strict_changed_key.rb)).

Not covered ([key_variants.rb](key_variants.rb)): when a model's `query_constraints` leave out its primary key, rows already
stored under that key stay hidden until a reload, as on 8.1; main returns them. An explicit `primary_key: :id` reads as on main,
so a preset id still has the problem there.

rails/rails 58877 (open) overlaps. It fixes the cleared `belongs_to` and the strict-loading half of the preset id, and
conflicts with main. rails/rails 60277 (open) makes the association's own reader follow a changed key, which is the `person_ids`
case above, not these three.

## Not fixed: `one?`, `many?`, `pick` and `cache_key`

On an empty association of a new owner they still load it, as on main, so a row inserted after the save is missed. Each
needs its own override in `CollectionProxy`. Astra accepts leaving them for a separate change.

## Not fixed: a singular association in a nested chain

When a nested `has_many :through` goes through a `has_one :through`, reading it on a new owner still leaves the
`has_one`s loaded as `nil`, so they stay `nil` after the save until a reload. 8.1 finds the records. Main and the fix
behave the same.

## Fixed separately: `pluck` and `ids`

cdbac993d (rails/rails 58372, merged 2026-08-05) makes `pluck` and `ids` on a new owner's collection return the records
in memory, as its CHANGELOG entry says. They also mark it as loaded, on every kind of collection, plain `has_many`
included. The parent 6fe06defa behaves like 8.1. [reads.rb](reads.rb) and the repro above show it. One Discourse
spec hits it; [PLK1](../plk1/README.md) fixes it.

## Review

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) approved 41345cb429, and before it 8c2325c9ef with three corrections to the PR
text, all adopted. It reran its three blocking cases and the case Neon found, on Ruby 4.0.7 and SQLite. Neon found the flaw
in 8c2325c9ef and approved 41345cb429. One case it lists is worse than main and the same as 8.1: with an `after_create` that
reads the association, a record built and saved on its own loses its join row when `size`, `empty?` or `include?` was the only
read before the save. On main that check happened to load the association.
