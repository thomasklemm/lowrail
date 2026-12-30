# TGC1: `touch` leaves generated columns changed

Rails main c79dafb115, 8-1-stable 90d8c33a0b, fix d0e8ec596c (fork branch `touch-keeps-generated-columns-2`), 2026-12-30,
Ruby 4.1.0, PostgreSQL 17. Found by a random test of single-record writes.

**Later the same day:** kamipo merged his own fix for `touch` (rails/rails 61254), which keeps the reload and clears the change, and cut our PR
to the filter for columns that were not selected (532420cc3c). On main 1e640f764a, with a lock column, only the update of a partial record
differs between main and that head ([main](runs/partial_generated-main-after-61254.txt), [head](runs/partial_generated-532420cc3c.txt)). The
rest of this page describes our first version.

**What breaks:** after `touch`, also through `belongs_to touch: true`, a record can have unsaved changes in a generated column. Then `lock!` and
`with_lock` raise "Locking a record with unpersisted changes is not supported", and the next `save` sends an extra `UPDATE` that raises
`lock_version`. On 8.1 the record has no changes. It happens on PostgreSQL when

* the record was loaded with a `select` that leaves the generated column out and its value isn't `NULL`, or
* the column's value in the database differs from the record's, for example after `update_columns` or another process's update.

For a record loaded without a float generated column, `touch` itself raises `NoMethodError: undefined method 'to_f' for an instance of Object`.
Neon found that; [generated_more.rb](generated_more.rb) shows it on main and not on 8.1 or the fix.

**Cause:** rails/rails 48628 (merged 2026-05-14) reloads generated columns after an `UPDATE`. `touch` uses the same method, but clears only the
changes of the columns it was asked to touch. rails/rails 59743 (2026-12-19) extended that to models with a lock column.

**Fix:** `touch` no longer reloads generated columns, as on 8.1. `update` still does, but only those the record has. Main also added a column
that was not selected, with a placeholder object as its old value in `saved_changes`.

**Rejected versions:** 4765e21e87 kept the reload in `touch` and counted those columns as touched. Astra showed that a deferred touch that
rolls back then leaves a value in the record that was never committed, without a change, and that a touch of a deleted row reported a change as
saved. 071c15d6e1 has the final library code; together with GRO1's 4c8ccd95cf, `touch` raised after a rolled back update, which GRO1 now fixes.
[touch_rejected.rb](touch_rejected.rb) reproduces all three.

**Reviews:** Astra and Neon approve d0e8ec596c. Neon noted that no test covers `touch` with a lock column; both reviewers' probes and
touch_partial.rb do.

## Results

Lines that differ from 8.1, with and without a lock column:

| Probe | Lines | main | fix |
| --- | --- | --- | --- |
| [touch_partial.rb](touch_partial.rb): partial `select`, `belongs_to touch: true` | 19 | 7 | 0 |
| [touch_generated.rb](touch_generated.rb): stale values | 20 | 12 | 4 |
| [partial_generated.rb](partial_generated.rb): updates of partial records | 22 | 4 | 4 |

The fix's remaining differences are intended or harmless: `update` returns the new generated value, and `attributes` has another key order. [Outputs](runs).

In 900 random sequences on PostgreSQL, main left a generated column changed after 340 of 4,684 steps, 8.1 after 306 and the fix after 329. The
fix's extra steps all follow a rolled back save, where the other changes stay too, as on main.

## Limits

* A generated column computed from `updated_at` stays old in the record after `touch` until the next update or reload, as on 8.1. Main refreshes it.
* After an `update`, main runs `normalizes` on the generated value the database returns, so the record can differ from what `find` reads. 8.1
  doesn't reload it. This is older than both fixes and neither changes it ([output](runs/generated_more.txt)).
* No app is confirmed to hit this.
