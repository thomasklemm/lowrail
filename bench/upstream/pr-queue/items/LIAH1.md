---
id: LIAH1
repo: rails/rails
kind: perf
area: ActiveModel::LazyIndexedAttributeSet#to_hash (index looked up again per key)
reviewer:
thread: T-01a230f0-c84f-7283-a21b-c52350ec9b21
branch:
head:
base: main
built_on: "24b33779f4"
depends_on: []
stacked_on:
alternative_of:
introduced_by: 59141
evidence: [docs/upstream/request-time-division.md, bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz]
impact: "Below the bar. LazyIndexedAttributeSet#to_hash iterates indexes.each_key and then calls index_for_name(name), which is indexes[name]; indexes.each_pair gives the same index without the second lookup and method call. Mastodon (TD1, Ruby 4.1.0 ZJIT, single thread): index_for_name under to_hash is 0.609% of request time (up to about 0.34 ms of 55.47 ms, ceiling, overlapping MATR1), all from app code calling #attributes to read one column; Lobsters and Discourse do not reach 0.5%. Per-call saving unknown until a micro runs."
rank:
risky: false
state: held
pr:
note: "2026-12-25 TD1: parked, not built (Does it matter: 0.6% of one app, and that app's calls are an app-side pattern). Related: Thomas closed #60016 (inline index_for_name and lookup at call sites) on 2026-11-27 as the wrong layer; this one uses the pair the loop already has instead of inlining. attributes_to_hash has the same each_key + index_for_name shape. Current main (2026-12-25) unchanged. Not built; below the bar. Ownership: no formal ownership check (DECISIONS) has run; this item is held, not opening, and needs one before any build."
passes: []
---

# Use the index the loop already has in LazyIndexedAttributeSet#to_hash

`LazyIndexedAttributeSet#to_hash` iterates the index keys and then looks each index up again by name. This iterates
the pairs instead, so each attribute's index comes from the loop.
