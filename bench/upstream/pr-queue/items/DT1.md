---
id: DT1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Model dirty tracking
reviewer: "rafaelfranca"
branch: thomasklemm/dt1-zero-overhead
head: "258fa523d0fce4fc2607e4ce60db4e60a39ddbe0"
base: main
built_on: "544db9a9ab"
introduced_by:
depends_on: []
stacked_on:
alternative_of: L6
impact: "Skips untouched raw-row attributes in Active Model dirty tracking via #touched_keys, keeps forgetting_assignments eager (preserving post-save row isolation and accessed_fields nil markers), fixes concurrent touched_keys materialization race, and aligns @mutations_from_database on #freeze while preserving forced changes. On Ruby 4.0.10, 30 columns: find + changed? 90 -> 59 objects (-31 objects; wall YJIT r2 78.99 -> 54.64 us, -30.7%, not JIT-flat in r2 so PR body claims objects only); find + update! 305 -> 305 objects (unchanged with eager forgetting_assignments)."
evidence: [bench/upstream/lead6/realworld-2026-11-27, bench/upstream/dt1/body/DT1-2026-11-27, bench/upstream/dt1/redesign-2026-12-19, bench/upstream/dt1/2026-12-20/wall-yjit, bench/upstream/dt1/2026-12-20-r2/wall-yjit]
rank:
risky: true
pr: 60777
state: merged
note: "2026-12-20 (rafaelfranca CHANGES_REQUESTED follow-up, Thomas approved addressing & replying): pushed follow-up commit 258fa523d0 on top of 58c2052887 (fast-forward), updated PR body to claim only dirty-check object savings (90 -> 59), and replied (issuecomment-7894522072). Reverted lazy forgetting_assignments to eager map(&:forgetting_assignment) per Rafael's recommendation; fixed concurrent touched_keys race (check untouched?(index) before lookup(index) with no stale @attributes snapshot); added AttributeMutationTracker#with_attributes (duplicating @forced_changes) and synced @mutations_from_database in ActiveRecord::Core#freeze and ActiveModel::Attributes#freeze; added regression tests in attribute_set_test.rb (incl. barrier-controlled concurrent test) and dirty_test.rb (freeze + in-place + forced change, accessed_fields on nil after save!, PG shared query-cache row after update!). Verified: ActiveModel (attribute_set, dirty, indexed_row) 108/329 0F/0E; AR SQLite3 dirty_test 66/412 0F/0E; AR PG dirty_test 69/417 0F/0E. Independent adversarial review caught unknown/uninitialized forced_changes leak on a513e63240 (reverted attr_names to attributes.touched_keys) and approved 258fa523d0. 2026-12-20-r2 YJIT benchmark (bench/upstream/dt1/2026-12-20-r2/wall-yjit): find + changed? 90 -> 59 objs (78.99 -> 54.64 us, -30.7%, not JIT-flat in r2 so body claims objects only); update! cases 305 -> 305 / 307 -> 307 / 518 -> 518 objs."
ownership: {date: 2026-12-20, checked: ["open PRs naming attr_names, touched_keys, forgetting_assignments, attribute_at, untouched?, forget_attribute_assignments, each that change activemodel/lib/active_model/attribute_mutation_tracker.rb, activemodel/lib/active_model/attribute_set.rb, activemodel/lib/active_model/dirty.rb, activemodel/lib/active_model/indexed_row.rb"], hits: ["names untouched?, changes its file (26 open PRs name it): rails/rails#58380 (PR, open, kamipo): Rewrite `store_accessor` on top of Active Model's attribute API"]}
passes:
  - {reviewer: thermos, head: "6776dc03e5d054edf90842539cbf03a563a1d7c6", date: 2026-12-20, verdict: nits, open: "no must-fix code bugs; nits (test assertions/coverage, commit message precision) applied on 58c2052887"}
  - {reviewer: thermos, head: "58c2052887b72f30f22ac8079bfa1eb4e32c291f", date: 2026-12-20, verdict: approve, open: "code, tests, commit message, body & 2026-12-20 numbers verified"}
  - {reviewer: thomas, head: "58c2052887b72f30f22ac8079bfa1eb4e32c291f", date: 2026-12-20, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-20"}
  - {reviewer: thermos, head: "a513e63240a8e69f094121e3ab241f8ba03b0d05", date: 2026-12-20, verdict: changes, open: "| @forced_changes.keys leaked unknown/uninitialized forced changes — reverted on 258fa523d0"}
  - {reviewer: thermos, head: "258fa523d0fce4fc2607e4ce60db4e60a39ddbe0", date: 2026-12-20, verdict: approve, open: "delta confirm approved; pushed, body updated, and replied to rafaelfranca"}
  - {reviewer: thomas, head: "258fa523d0fce4fc2607e4ce60db4e60a39ddbe0", date: 2026-12-20, verdict: approve, open: "approved addressing rafaelfranca review, pushing follow-up commit, and replying in chat 2026-12-20"}
---

# Skip attributes that are only in the row when tracking changes

`ActiveModel::AttributeMutationTracker` iterates `attributes.keys`, which forces `LazyIndexedAttributeSet` to instantiate an `Attribute::FromDatabase` for every untouched column in the result row on any dirty check (`changed?`, `changes_to_save`, `changed_attribute_names`, etc.).

This adds `#touched_keys` to the attribute set classes so `AttributeMutationTracker` skips columns that are still only in the raw row (never built or cast). `LazyIndexedAttributeSet#touched_keys` checks `untouched?(index)` before `lookup(index)` without snapshotting `@attributes`, so concurrent materialization cannot hide an in-place edit. `#freeze` in `ActiveRecord::Core` and `ActiveModel::Attributes` keeps `@mutations_from_database` aligned with the cloned attribute set while preserving any explicitly forced changes.

`forgetting_assignments` stays eager (`map(&:forgetting_assignment)`) so post-save rows remain detached from mutable result arrays and `accessed_fields` preserves `nil` reads.

Allocated objects per call on a 30-column Active Record model (Ruby 4.0.10, YJIT):

| | Before | After | Objects |
| --- | ---: | ---: | ---: |
| `find`, then `changed?` | 90 | 59 | −31 |
| `find`, then `update!` (one column) | 305 | 305 | 0 |
| materialized, then `update!` | 307 | 307 | 0 |
