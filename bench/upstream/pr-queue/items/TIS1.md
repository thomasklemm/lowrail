---
id: TIS1
repo: rails/rails
kind: perf
area: Active Record, Relation#tables_in_string
reviewer: kamipo
thread: T-01a2c362-4a3c-70bb-be23-3dbb8f97f1c7
branch: thomasklemm/table-names-word-start
head: "dbd4d199f78cda6b8b85ae0ba45b9d83953234e9"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 61076
depends_on: []
stacked_on:
alternative_of:
impact: "Priced from census 16 profiles: tables_in_string took 7.87% of Lobsters' story.json, over 1% in 2 of 130 operations, both in one app. #61076 made that page 1.52% dearer (A/A 0.05). Measured on this head, Ruby 4.1.0 interpreter instructions per request: story.json -4.36% (A/A 0.06), story -1.04% (0.13); comment preview +0.19% (0.11); the other eight Lobsters operations inside A/A. Per call, a query with a string join and a reference: -3.1% interpreter, -6.5% YJIT (400 warmup calls), -6.5% ZJIT (100), flat windows. Ten chained writes, which never call it, +0.18% ZJIT (A/A 0.02). Scans string joins for includes with references, and complex order terms for limited eager loads. Objects: story +2.10 (A/A 2.00), otherwise inside A/A. No wall time measured; no JIT run of whole requests."
evidence: [bench/upstream/census16/branches-20261230.tar.xz, bench/upstream/census16/percall-20261230.tar.xz, bench/upstream/census16/table-names.patch, bench/upstream/census16/table_names.rb, bench/upstream/census16/read-20270102.tar.xz]
rank:
risky: true
state: held
pr:
note: "2026-12-30: held for the coordinator; local branch only, not pushed. One line. 3,015,539 generated strings return the same tables as main. Slowest input: SQL made only of one-letter words, tables_in_string alone +24% at 2,000 bytes, and only short dotted names +7%; ordinary join SQL -33% at 100 bytes and -38% at 2,000. Full SQLite suite, seed 4242: 0 failures, 4 errors that main has too (no sqlite3 command here). No new test: results do not change. #61076 widened the regexp on purpose (its test covers one-letter aliases); its description and comments don't mention the cost. The retry from every letter is older. The lookbehind skips a letter after another ASCII letter or underscore, so 1a.b still gives a. Before any proposal: the ZJIT stats pass and wall time on Ruby master, the CI and contribution checks, the PostgreSQL and MySQL suites a Neon review and Thomas's pass."
ownership: {date: 2026-12-30, checked: ["no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/table-names-word)"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c4fe-6c6a-70da-86be-7ed43a742bba, head: "dbd4d199f78cda6b8b85ae0ba45b9d83953234e9", date: 2026-12-30, verdict: nits, open: "code approved; wording of the item and record, applied"}
---

# Look for table names in string joins from the start of each word

When a relation uses `includes` and references a table, Active Record scans its string joins for table names. The regexp tries every letter of a word that isn't a table name: `INNER` is tried from `I`, then from each `N`, and so on.

If a match fails from one letter, it also fails from the next, because both can only end in the same places. Skip letters that follow another ASCII letter or an underscore. The names found stay the same.

Instructions to load `Post.includes(:author).joins("INNER JOIN …").order("a2.name")` on Ruby 4.1.0 with YJIT:

| Before | After |
| ---: | ---: |
| 1,018,163 | 951,569 |
