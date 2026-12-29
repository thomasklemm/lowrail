# HMT1: a `has_many :through` stays empty after an empty read on a new owner

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 124d3465de (fork branch `has-many-through-empty-read`),
2026-12-29. Found by Spree's suite in the [app-suite round](../../../docs/upstream/app-suites.md).

**Cause:** 66a63fcd9 (rails/rails 60877, merged 2026-12-26) reads a new owner's `has_many :through` from the records in
memory. `size`, `empty?`, `any?`, `include?` and the ids reader load the association to do that. When it is empty it
stays marked as loaded, so the first read after the save returns nothing. Its parent 7044c2890 behaves like 8.1.
`has_and_belongs_to_many` is affected too; an association with a scope anywhere in its chain is not.
Repro: [through_loaded_on_new_record.rb](../app_suites/through_loaded_on_new_record.rb).

**Fix:** `records_in_memory` returns the records of an empty, unloaded collection without marking it as loaded. The
readers above use it, and so does the walk through a nested association. A collection that is loaded, or holds records
added directly, goes through `records` as on main.

**Rejected versions**, both by the review:

* 169dfdc5b0 (never pushed) moved `@loaded = false` above the early return. `to_a` then queried again after the save, so
  a strict-loading owner raised where 8.1 returns `[]`.
* 7ae5916c55 never marked the collection, not even one with built records. A strict-loading owner raised on `to_a` after
  `build`, an ids read and `save!`. With an `after_create` that reads the collection, a built and saved record lost its
  join row. A `to_a` before a through record was built returned `[]` after the save. [loads.rb](loads.rb) has these cases;
  main and the fix agree on all 28.

## Results

| | main + the two new tests | fix |
| --- | --- | --- |
| Association, autosave and nested-attributes tests, SQLite, 2,520 runs | 2 failures, the new tests | 0 |
| The same on PostgreSQL, 2,597 runs | 2 failures, the new tests | 0 |
| Spree `category_spec.rb`, 22 examples | 2 failures | 0 |

Rails tests ran on Ruby 4.1.0, Spree and the probes on 4.0.10. The probes ran on SQLite only.

[side_effects.rb](side_effects.rb) checks strict loading and which other associations a read leaves loaded. The fix gives
8.1's output except on the five `badge_tags` lines, where it matches main (below).

[break.rb](break.rb) runs 651 cases: reads before the save and inside its callbacks, `<<`, `build`, `=` and `delete`
around them, nested associations and `has_and_belongs_to_many`. 166 differ from 8.1 on main and 62 with the fix
([runs](runs)):

| Cases | Difference from 8.1 that remains |
| --- | --- |
| 34 | `pluck` still marks the association as loaded: cdbac993d, below |
| 24 | `empty?`, `size` or `include?` after `build` leaves the association loaded, as on main. In 6 of them a row inserted after the save is missed until a reload |
| 4 | `to_a` and `first` see records built through the join model: the purpose of rails/rails 60877 |

## Not fixed: a singular association in a nested chain

When a nested `has_many :through` goes through a `has_one :through`, reading it on a new owner still leaves the
`has_one`s loaded as `nil`, so they stay `nil` after the save until a reload. 8.1 finds the records. Main and the fix
behave the same.

## Recorded only: `pluck` and `ids`

cdbac993d (rails/rails 58372, merged 2026-08-05) makes `pluck` and `ids` on a new owner's collection return the records
in memory, as its CHANGELOG entry says. They also mark it as loaded, on every kind of collection, plain `has_many`
included. The parent 6fe06defa behaves like 8.1. [reads.rb](reads.rb) and the repro above show it. No app in the round
hits it so far, so no fix is built.

## Review

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) approved 124d3465de and its commit message without must-fixes, after
rejecting the two versions above. It ran break.rb and the loads.rb cases itself on Ruby 4.0.7, and also compared
polymorphic, STI and composite-key sources with main: the same values and query counts.
