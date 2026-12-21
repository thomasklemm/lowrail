---
id: RM1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Relation::Merger
reviewer: "rafaelfranca / byroot / kamipo"
branch: thomasklemm/ar-merger-fast-path
head: "271559961b1d009fb4475f33595c51adce3cce69"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Iterates `other.values_for_merge` directly in `Relation::Merger#merge` when `:unscope` and `:extending` are absent (avoiding 13-key scan and wasted empty `table_name_qualified_unscope_values` Array), skips non-clause merge helpers when `values.empty?`, and skips `WhereClause#merge` when both sides are empty. `where.merge(where)`: 11 -> 8 objs (-3), Callgrind Ir 32,819 -> 25,218 (-23.2%, A/A 0.06%, 6/6 JIT-flat), Ruby 4.0.10 YJIT 4.80 -> 3.72 us (-21.9%, 30/30 JIT-flat), Ruby 4.1.0dev ZJIT 5.28 -> 4.05 us (-21.9%, 30/30 JIT-flat). `where.merge(all)`: 10 -> 7 objs, YJIT 3.60 -> 1.99 us (-44.7%), ZJIT 3.31 -> 1.82 us (-44.0%). End-to-end PG census (changed SQL: 0): pingcrm 8/8 (-6.9/-10.1), casa 9/10 (-33.3/-153.7), rubygems 8/8 (-30.9/-81.8)."
evidence: [bench/upstream/rm1/2026-12-21/cg-yjit, bench/upstream/rm1/2026-12-21/wall-yjit, bench/upstream/rm1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60806
state: ready
note: "2026-12-21: AR merging_test + relations_test 418 runs, 1418 assertions, 0F/0E on PG; adversarial review PASS; end-to-end verified on pingcrm, casa, rubygems (25/26 workloads moved, 0 regressions, changed SQL: 0)."
ownership: {date: 2026-12-21, checked: ["open PRs naming merge, merge_clauses that change activerecord/lib/active_record/relation/merger.rb"], hits: ["names merge, changes its file (346 open PRs name it): rails/rails#53895 (PR, open, fatkodima): Fix `merge` with `unscope` relations of different classes","names merge, changes its file (346 open PRs name it): rails/rails#56205 (PR, open, tahsin352): Generate correct CTE while using merge with with_recursive modifier, fixes #56145","names merge, changes its file (346 open PRs name it): rails/rails#44831 (PR, open, jguecaimburu): Fix `has_many :through` association when through merges relation from other table","names merge, changes its file (346 open PRs name it): rails/rails#50886 (PR, open, joshuay03): [Fix #50812] Don't duplicate selects, inner and outer joins when merging with STI"]}
passes:
  - {reviewer: thermos, head: "271559961b1d009fb4475f33595c51adce3cce69", date: 2026-12-21, verdict: approve, open: "verified unscope/extending ordering, disjointness of 11 NORMAL_VALUE_BANG_METHODS, no-op of 7 helpers when values.empty?, empty WhereClause#merge, and UnmodifiableRelation"}
  - {reviewer: thomas, head: "271559961b1d009fb4475f33595c51adce3cce69", date: 2026-12-21, verdict: approve, open: "approved evaluating, reviewing, and opening winning PRs in chat 2026-12-21"}
---

# Avoid scanning empty values and merging empty clauses in `Relation::Merger`

### Motivation / Background

On every non-skipped `ActiveRecord::Relation::Merger#merge`:

- `NORMAL_VALUE_BANG_METHODS.each` scans all 13 keys even when `other` only sets one or two values, and calls `other.table_name_qualified_unscope_values` (allocating an empty `Array`) even when `:unscope` is absent.
- `merge_clauses` calls `WhereClause#merge` even when both sides are empty (the common case for `having_clause`), allocating a temporary `Array` and `WhereClause` only to discard them.
- When `other` has no values (`values.empty?`), all seven non-clause `merge_*` helpers still run and check empty getters.

### Detail

- Iterate `values` directly when `:unscope` and `:extending` are absent, keeping the original `NORMAL_VALUE_BANG_METHODS` order whenever either is present.
- Skip the non-clause `merge_*` helpers when `values.empty?` (still running `relation.none!` and `merge_clauses`).
- Skip `WhereClause#merge` in `merge_clauses` when both `relation` and `other` clauses are empty.

### Additional information

Per-call cost (Ruby 4.0.10 YJIT & Ruby 4.1.0dev ZJIT):

| Benchmark | Objects | Instructions (YJIT) | Time (YJIT) | Time (ZJIT) |
| --- | ---: | ---: | ---: | ---: |
| `where.merge(where)` | 11 → 8 | 32,819 → 25,218 Ir (−23.2%) | 4.80 → 3.72 µs (−21.9%) | 5.28 → 4.05 µs (−21.9%) |
| `where.merge(all)` | 10 → 7 | — | 3.60 → 1.99 µs (−44.7%) | 3.31 → 1.82 µs (−44.0%) |
