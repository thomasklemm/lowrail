# PLK1: `pluck` and `ids` on an unsaved owner hide rows inserted after the save

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 97def3f300 (fork branch `pluck-new-owner-keeps-unloaded-2`, one commit
on HMT1's 41345cb429), 2026-12-29. Found by Discourse's suite in the
[app-suite round](../../../docs/upstream/app-suites-2026-12-29.md): `cooked_post_processor_spec.rb:1433` passes on main when only
`pluck` changes.

**Cause:** cdbac993d (rails/rails 58372, merged 2026-08-05) makes `pluck` on a new owner's collection read `records`, and
`ids` goes through `pluck`. Answering from memory is deliberate and in the CHANGELOG. `records` also marks the collection
as loaded, so rows inserted after the save are missed until a reload. The parent 6fe06defa behaves like 8.1.
Repro: [pluck_on_new_owner.rb](../app_suites/pluck_on_new_owner.rb).

**Is the loading intended?** Nothing in the pull request says so. It has two comments and no review comments. The
maintainer's only remark on the behavior: "The asymmetry (persisted owners could already see the in-memory target, but
new-record owners could not) seems like a bug." The description says only "Read the target instead". We found no later
commit, issue or pull request about it.

**Fix:** `pluck` reads an empty collection through `records_in_memory`, which HMT1 adds and which doesn't load. A collection
with built or assigned records goes through `records` as on main. HMT1's ids reader follows the same rule.

**Rejected version:** 9a44e6a12f never loaded. With an `after_create` that reads the collection, a built record that was saved on
its own after the `pluck` lost its join row, which 8.1 and main keep. With an `includes` scope, `ids` changed after a `pluck`.

## Results

[matrix.rb](matrix.rb) calls `pluck` and `ids` on plain `has_many`, `has_many :through` and `has_and_belongs_to_many` with
nothing, a built record, an assigned saved record, or a record built on the join model ([runs](runs)):

| Before the call | 8.1 | main | fix |
| --- | --- | --- | --- |
| Nothing | `[]`; the inserted row is seen after the save | `[]`; the row is missed | as 8.1 |
| `build` | `[]`; both are seen | the built record; the inserted row is missed | as main |
| `<<` with a saved record | `pluck` `[]`, `ids` the id; the inserted row is missed | both answer; the row is missed | as main |
| A record built on the join model | `[]`; both are seen | the record; both are seen | as main |

Every built or assigned record keeps its row in all of these. Of HMT1's 651 [break.rb](../hmt1/break.rb) cases, 12 still
differ from 8.1 with this fix and 38 with HMT1 alone: 8 are `pluck` after `build`, and 4 are what rails/rails 60877 changed on
purpose.

An empty `pluck` now behaves like no read at all. In three cases main's load happened to help, and these behave as on 8.1
again: a record built and saved on its own after the `pluck` loses its join row when an early `after_create` reads the
collection, `ids` with an `includes` scope misses a record built after the `pluck`, and a strict-loading owner raises on
`to_a` after the save. For the same reason `pick`, `one?`, `many?`, `include?` and `find` on a plain `has_many` miss a record
built after an empty `pluck`, as they do on main without the `pluck`. A collection extension that overrides `records` or
`load_target` is no longer asked by an empty `pluck`, as on 8.1.

`pick` on an empty `has_many :through` still marks it as loaded, as on main; 8.1 doesn't. The fix leaves it.

Rails tests on Ruby 4.1.0: all of Active Record on SQLite, 11,207 runs, with the 4 errors main has too (no `sqlite3` program
here); all of Active Record on PostgreSQL, 12,693 runs, 0 failures; association, autosave, nested-attributes, calculation and
strict-loading tests on MariaDB 11.8 with Trilogy, 2,859 runs, 0 failures.

## Without HMT1

The smallest version that stands alone on main is
`(@association.target.empty? ? @association.target : records).pluck(*column_names)`. It passes the association and calculation
tests. It differs in one row above: a `has_many :through` ignores records built on the join model again, as 8.1 does.

## Review

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) rejected 9a44e6a12f and approved 97def3f300, on Ruby 4.0.7 and SQLite.
Neon approved 97def3f300 on Ruby 4.0.10 and SQLite and found the extension, `pick` and `one?` cases, which we reproduced.
