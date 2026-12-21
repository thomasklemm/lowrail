---
id: PB1
thread: T-5e754e19-99b0-4e8f-a99e-54e33d83686f
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PredicateBuilder
reviewer: "rafaelfranca / byroot / kamipo"
branch: thomasklemm/ar-predicate-builder-each
head: "345cb510db3b0f9b754cb3be1c100033c9ae41ce"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Replaces `Hash#flat_map` with `Hash#each` + `Array.try_convert` in `PredicateBuilder#expand_from_hash`, eliminating `N` `[key, value]` pair Arrays + 1 internal `T_IMEMO` per call. `expand_from_hash (1 key)`: 6 -> 4 objs (-2), Callgrind Ir 14,646 -> 13,702 (-6.4%, A/A 0.03%, 6/6 JIT-flat), Ruby 4.0.10 YJIT 2.12 -> 1.96 us (-8.4%, 30/30 JIT-flat), Ruby 4.1.0dev ZJIT 1.93 -> 1.71 us (-11.9%, 30/30 JIT-flat). `expand_from_hash (2 keys)`: 10 -> 7 objs (-3), YJIT 4.08 -> 3.87 us (-5.5%), ZJIT 3.66 -> 3.29 us (-9.9%). End-to-end PG census (26/26 workloads moved, 0 regressions, changed SQL: 0): pingcrm 8/8 (-7.4/-16.7), casa 10/10 (-49.2/-257.3), rubygems 8/8 (-29.4/-85.8)."
evidence: [bench/upstream/pb1/2026-12-21/cg-yjit, bench/upstream/pb1/2026-12-21/wall-yjit, bench/upstream/pb1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60807
state: ready
note: "2026-12-21: AR predicate_builder_test + where_test + where_chain_test 199 runs, 365 assertions, 0F/0E on PG; adversarial review PASS (18/18 differential cases verified on Ruby 4.0.10); end-to-end verified on pingcrm, casa, rubygems (26/26 workloads moved, 0 regressions, changed SQL: 0)."
ownership: {date: 2026-12-21, checked: ["open PRs naming expand_from_hash that change activerecord/lib/active_record/relation/predicate_builder.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "345cb510db3b0f9b754cb3be1c100033c9ae41ce", date: 2026-12-21, verdict: approve, open: "verified 18 differential cases for Array.try_convert vs flat_map_i, BasicObject, to_ary, through_reflection?, and all expand_from_hash branches"}
  - {reviewer: thomas, head: "345cb510db3b0f9b754cb3be1c100033c9ae41ce", date: 2026-12-21, verdict: approve, open: "approved evaluating, reviewing, and opening winning PRs in chat 2026-12-21"}
---

# Avoid per-entry Array allocations in `PredicateBuilder#expand_from_hash`

### Motivation / Background

`Hash` does not override `Enumerable#flat_map`, so `attributes.flat_map` in `ActiveRecord::PredicateBuilder#expand_from_hash` allocates a `[key, value]` pair `Array` for every entry in `attributes` plus an internal `T_IMEMO` wrapper, in addition to the returned `Array`.

### Detail

Build the `predicates` `Array` with `attributes.each` and flatten `Array` / `to_ary` results with `Array.try_convert(predicate)` (matching `Enumerable#flat_map`'s `rb_check_array_type` semantics).

### Additional information

Per-call cost of `PredicateBuilder#expand_from_hash` (Ruby 4.0.10 YJIT & Ruby 4.1.0dev ZJIT):

| Keys | Objects | Instructions (YJIT) | Time (YJIT) | Time (ZJIT) |
| --- | ---: | ---: | ---: | ---: |
| 1 key | 6 → 4 | 14,646 → 13,702 Ir (−6.4%) | 2.12 → 1.96 µs (−8.4%) | 1.93 → 1.71 µs (−11.9%) |
| 2 keys | 10 → 7 | — | 4.08 → 3.87 µs (−5.5%) | 3.66 → 3.29 µs (−9.9%) |
