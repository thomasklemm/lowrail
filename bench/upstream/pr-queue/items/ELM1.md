---
id: ELM1
repo: rails/rails
kind: perf
area: Active Record, Relation#eager_loading?
reviewer: kamipo
thread: T-01a2c362-4a3c-70bb-be23-3dbb8f97f1c7
branch: thomasklemm/eager-loading-memo
head: "79cfb2f8c7456f2499239354810ad13a100bf6e3"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
depends_on: []
stacked_on:
alternative_of:
impact: "Withdrawn head; these savings no longer support a proposal. Priced before building from census 16 profiles: references_eager_loaded_tables? took 8.44% of Lobsters' story.json, 4.51% and 4.31% of two Fizzy pages, over 1% in 5 of 130 operations and nothing in the median one. Measured on this head, Ruby 4.1.0 interpreter instructions per request: Lobsters story.json -5.61% (A/A 0.01), Fizzy board -2.78% (0.09), cards.json -2.69% (0.04), Lobsters story -1.26% (0.07), Fizzy cards -0.66% (0.05). Per call -10% to -18% interpreter, -17% to -18% YJIT, -18% to -19% ZJIT on includes with a join and a reference to the joined table. No wall time measured. Whole requests under YJIT ran only on the earlier head 5b724ea1ca and did not settle; ZJIT whole requests were not run."
evidence: [bench/upstream/census16/branch-20261230.tar.xz, bench/upstream/census16/eager-loading.patch, bench/upstream/census16/eager_loading.rb, bench/upstream/census16/read-20270102.tar.xz]
rank:
risky: true
state: superseded
pr:
note: "2026-12-30: this head is withdrawn. A remembered false goes stale when an association scope, a table name or a caller's join string changes between queries: main returns the record, this head raises StatementInvalid (Astra review, reproduced by bench/upstream/census16/stale_answers.rb). Followed by EJD1, which does not cache false and clears the previous join dependency at query start; EJD1 is withdrawn too. Earlier note: 2026-12-30: local branch only, not pushed. Behaviour changes in one direction: a kept true no longer outlives a change to the relation, and an association proxy answers for its current scope. Full SQLite suite with seed 4242 on 2baa410b95 (same library code): 11,200 runs, 0 failures, 4 errors that main has too (no sqlite3 command here). 16,000 random chains: 28 differ, each a stale true on main; the branch's last answer always matched a fresh copy. 12,000 proxy cases: 31 differ, 30 in to_sql cases and one count that main gets wrong. After to_sql on such a proxy a bang method can now raise UnmodifiableRelation, as it already does on a plain relation. Small costs: ten value writes +0.4% interpreter; some small Fizzy operations +0.1% to +0.3% just outside A/A, which an earlier head with the same writes did not repeat. An initializer line was dropped because it grew every association proxy from 128 to 160 bytes. MySQL and PostgreSQL suites not run."
ownership: {date: 2026-12-30, checked: ["no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/eager-loading-me)"], hits: []}
passes:
  - {reviewer: thermos-astra, orb: T-01a2c4fe-6c6a-70da-86be-7ed43a742bba, head: "79cfb2f8c7456f2499239354810ad13a100bf6e3", date: 2026-12-30, verdict: changes, open: "a remembered false goes stale without a value write; hold"}
---

# Remember when a relation doesn't need eager loading

Loading a relation asks `eager_loading?` three times, but only a `true` answer is remembered. When a relation uses `includes` and refers to a table it joins, each call builds the joins again and scans the SQL of string joins to find out that the reference is already covered:

```ruby
Post.includes(:author).joins(:comments).order("comments.id").load
```

Remember `false` too, and forget the answer whenever a value changes, because bang methods can change a relation after it was asked. This also fixes a `true` that outlived the `includes` that caused it:

```ruby
posts = Post.includes(:author).references(:authors)
posts.eager_loading? # => true
posts.unscope!(:includes)
posts.eager_loading? # => true, now false
```

An association proxy takes its values from its scope, so it now asks the scope.

Instructions per call on Ruby 4.1.0 with SQLite and five posts, without a JIT:

| | Before | After |
| --- | ---: | ---: |
| `includes(:author).joins(:comments).order("comments.id")` | 2,764,335 | 2,275,605 |
| `includes(:author).joins("INNER JOIN …").order("a2.name")` | 2,106,494 | 1,889,632 |
| `includes(:author)` | 1,619,462 | 1,604,295 |

