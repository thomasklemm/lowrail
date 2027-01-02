---
id: EJD1
repo: rails/rails
kind: perf
area: Active Record, Relation#instantiate_records
reviewer: kamipo
thread: T-01a2c362-4a3c-70bb-be23-3dbb8f97f1c7
branch: thomasklemm/load-join-dependency
head: "dd94352117c08adef78af9d94e5551625e450630"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
depends_on: []
stacked_on:
alternative_of:
impact: "Withdrawn head; these savings do not support a proposal. Priced from census 16 profiles: references_eager_loaded_tables? took 8.44% of Lobsters' story.json, over 1% in 5 of 130 operations, nothing in the median one. This reduces the eager-loading checks that build joins from three to two. Measured on this head, Ruby 4.1.0 interpreter instructions per request: Lobsters story.json -2.80% (A/A 0.06), story -0.58% (0.13); Fizzy cards.json -0.87% (0.07), board -0.70% (0.07), cards -0.68% (0.05). Eight other operations rose 0.04-0.13% outside A/A. Per call, includes with a join and a reference to the joined table: -5% to -9% interpreter, -8% to -9% YJIT, -9% to -10% ZJIT, flat windows (string join under YJIT only after 100 warmup calls, not 400). No wall time measured; no JIT run of whole requests."
evidence: [bench/upstream/census16/branches-20261230.tar.xz, bench/upstream/census16/percall-20261230.tar.xz, bench/upstream/census16/load-join-dependency.patch, bench/upstream/census16/eager_loading.rb, bench/upstream/census16/read-20270102.tar.xz]
rank:
risky: true
state: closed
pr:
note: "2026-12-30: withdrawn, wrong on this head; local branch only, not pushed. Loading the relation again from an sql.active_record subscriber while its eager loading query runs returns records without an ID; main returns the record, or raises NoMethodError when the nested load succeeds (Astra review, reproduced by bench/upstream/census16/reentrant_load.rb). Known fix, unbuilt: keep the clear, and set @_join_dependency after select_all returns. It would need a regression test, new measurements and a third exactness round, so it is parked. Followed ELM1: does not cache false; clears the previous join dependency at query start. Under 1% on every page except one. Already eager loading queries +0.25% interpreter. Full SQLite suite, seed 4242: 0 failures, 4 errors that main has too (no sqlite3 command here). Probes of changing scopes, async loads and empty or contradictory relations match main. Passing the answer to preload_associations would save more but raises ArgumentError in gems that override it with one argument (ar_lazy_preload 2.1.3)."
ownership: {date: 2026-12-30, checked: ["no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/load-join-depend)"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c4fe-6c6a-70da-86be-7ed43a742bba, head: "dd94352117c08adef78af9d94e5551625e450630", date: 2026-12-30, verdict: changes, open: "a nested load during the query returns records without an ID"}
---

# Use the query's join dependency to decide how to instantiate records

Loading a relation asks `eager_loading?` before the query and again when it instantiates the rows. A `false` isn't remembered, so a relation that uses `includes` and refers to a table it joins builds its joins again to learn what the query already decided:

```ruby
Post.includes(:author).joins(:comments).order("comments.id").load
```

Only an eager loading query leaves a join dependency, so check for that instead. It is cleared before each query, because an empty or failed one leaves it behind.

Instructions to load the example on Ruby 4.1.0 with YJIT:

| Before | After |
| ---: | ---: |
| 1,101,662 | 1,011,276 |
