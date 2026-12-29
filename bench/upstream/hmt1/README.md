# HMT1: a `has_many :through` stays empty after an empty read on a new owner

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 7ae5916c55 (fork branch `has-many-through-empty-read-on-new-owner`),
2026-12-29. Found by Spree's suite in the [app-suite round](../../../docs/upstream/app-suites.md).

**Cause:** 66a63fcd9 (rails/rails 60877, merged 2026-12-26) reads a new owner's `has_many :through` from the records in
memory. `size`, `empty?`, `any?`, `include?` and the ids reader load the association to do that. When it is empty it
stays marked as loaded, so the first read after the save returns nothing. Its parent 7044c2890 behaves like 8.1.
`has_and_belongs_to_many` is affected too; an association with a scope anywhere in its chain is not.
Repro: [through_loaded_on_new_record.rb](../app_suites/through_loaded_on_new_record.rb).

**Fix:** a `records_in_memory` that finds the records without loading any association. Those readers use it, and so
does the walk through a nested association.

**Rejected first version (169dfdc5b0, never pushed):** moving `@loaded = false` above the early return. It made `to_a`
query again after the save, so a strict-loading owner raised where 8.1 returns `[]` (found in review), and it left
three side effects on nested associations unfixed.

## Results

| | main + the two new tests | fix |
| --- | --- | --- |
| Association, autosave and nested-attributes tests, SQLite, 2,520 runs | 2 failures, the new tests | 0 |
| The same on PostgreSQL, 2,597 runs | 2 failures, the new tests | 0 |
| Spree `category_spec.rb`, 22 examples | 2 failures | 0 |

Rails tests ran on Ruby 4.1.0, Spree and the probes on 4.0.10. The probes ran on SQLite only.

[side_effects.rb](side_effects.rb) checks strict loading and which other associations a read leaves loaded: the fix gives
8.1's output on every line.

[break.rb](break.rb) runs 651 cases: reads before the save and inside its callbacks, `<<`, `build`, `=` and `delete`
around them, nested associations and `has_and_belongs_to_many`. 166 differ from 8.1 on main and 46 with the fix
([runs](runs)):

| Cases | Difference from 8.1 that remains |
| --- | --- |
| 34 | `pluck` still marks the association as loaded: cdbac993d, below |
| 8 | the ids reader after `build` no longer loads the association, so a read after the save makes one more query and sees rows inserted since |
| 4 | `to_a` and `first` see records built through the join model: the purpose of rails/rails 60877 |

## Recorded only: `pluck` and `ids`

cdbac993d (rails/rails 58372, merged 2026-08-05) makes `pluck` and `ids` on a new owner's collection return the records
in memory, as its CHANGELOG entry says. They also mark it as loaded, on every kind of collection, plain `has_many`
included. The parent 6fe06defa behaves like 8.1. [reads.rb](reads.rb) and the repro above show it. No app in the round
hits it so far, so no fix is built.
