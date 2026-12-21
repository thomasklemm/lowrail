---
id: PGK1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, ConnectionAdapters / PostgreSQL / QueryCache
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/pg-kwargs-super
head: "923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Replaces bare `super` with explicit keyword forwarding in 5 hot Active Record connection adapter methods (`PostgreSQLAdapter#skip_verification?`, `PostgreSQL::DatabaseStatements#insert`/`#exec_insert`/`#_exec_insert`, and `QueryCache#select_all` uncached branch). On `PostgreSQLAdapter#skip_verification?`: 1 -> 0 objs, Callgrind Ir 2,924 -> 1,993 (-31.8%, A/A 0.00%, 6/6 JIT-flat), Ruby 4.0.10 YJIT 0.37 -> 0.20 us (-45.8%, A/A +0.1%, 30/30 JIT-flat), Ruby 4.1.0dev ZJIT 0.56 -> 0.38 us (-31.6%, A/A -0.0%, 30/30 JIT-flat). End-to-end PG census (changed SQL: 0): pingcrm 8/8 workloads moved (median -3.3 / min -6.0 objs/req), casa 10/10 workloads moved (median -16.2 / min -64.2 objs/req)."
evidence: [bench/upstream/pgk1/2026-12-21/cg-yjit, bench/upstream/pgk1/2026-12-21/wall-yjit, bench/upstream/pgk1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60805
state: ready
note: "2026-12-21: discovered directly from end-to-end PG census on pingcrm (4.12 Hash/req, #2 PG-adapter site) and casa (23.60 Hash/req, #3 PG-adapter site); regression introduced by rails#60561. ActiveRecord PG + QueryCache tests 214 runs, 657 assertions, 0F/0E; adversarial review PASS (YARV disassembly confirms invokesuper <SUPER|KWARG> with 0 Hash allocs)."
ownership: {date: 2026-12-21, checked: ["open PRs naming select_all, insert, exec_insert, _exec_insert, skip_verification? that change activerecord/lib/active_record/connection_adapters/abstract/query_cache.rb, activerecord/lib/active_record/connection_adapters/postgresql/database_statements.rb, activerecord/lib/active_record/connection_adapters/postgresql_adapter.rb"], hits: ["names select_all, changes its file (7 open PRs name it): rails/rails#60776 (PR, open, thomasklemm): Cache resolved PostgreSQL result types in HashLookupTypeMap","names select_all, changes its file (7 open PRs name it): rails/rails#60605 (PR, open, kamipo): Apply an association scope's `limit`/`offset` per record in `preload` and `eager_load`","names insert, changes its file (73 open PRs name it): rails/rails#59549 (PR, open, williantenfen): Support `ON CONFLICT ... DO SELECT` in `insert_all` - (Psql 19+ only)","names insert, changes its file (73 open PRs name it): rails/rails#48418 (PR, open, nvasilevski): Raise if `exec_insert` and `insert` are used with an unsupported `returning` value","names insert, changes its file (73 open PRs name it): rails/rails#48513 (PR, open, TakuyaKurimoto): Allow insert_all/upsert_all to use an array of models","names insert, changes its file (73 open PRs name it): rails/rails#59890 (PR, open, azmi2409): Fix #59886: Prevent data-modifying CTEs and multiple statements while preventing writes","names insert, changes its file (73 open PRs name it): rails/rails#59815 (PR, open, bdewater-thatch): Add unlogged: option to create_table for PostgreSQL","names insert, changes its file (73 open PRs name it): rails/rails#49842 (PR, open, fatkodima): Support `uuid` type for MariaDB 10.7.0+","names insert, changes its file (73 open PRs name it): rails/rails#53487 (PR, open, zvkemp): fix incorrect notification order in raw_execute"]}
passes:
  - {reviewer: thermos, head: "923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a", date: 2026-12-21, verdict: approve, open: "all 5 super sites verified against superclass signatures, local mutations, implicit block forwarding, and YARV bytecode"}
  - {reviewer: thomas, head: "923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a", date: 2026-12-21, verdict: approve, open: "approved opening PGK1 in chat 2026-12-21"}
---

# Avoid keyword hash allocations from bare `super` in connection adapters

### Motivation / Background

In Ruby, bare `super` inside a method with keyword arguments allocates a keyword `Hash` on every call (`invokesuper <ZSUPER|KW_SPLAT>`). In `PostgreSQLAdapter#skip_verification?`, which runs on every PostgreSQL query, this allocates one `Hash` per query. The same happens in `PostgreSQL::DatabaseStatements` insert wrappers and the uncached branch of `QueryCache#select_all`.

### Detail

Pass keyword arguments explicitly to `super` (`invokesuper <SUPER|KWARG>`, zero allocations) in:

- `PostgreSQLAdapter#skip_verification?`
- `PostgreSQL::DatabaseStatements#insert`, `#exec_insert`, and `#_exec_insert`
- `ConnectionAdapters::QueryCache#select_all` (matching the explicit `super(...)` already used in the cached branches above it)

### Additional information

Per-call cost of `PostgreSQLAdapter#skip_verification?` (Ruby 4.0.10 YJIT & Ruby 4.1.0dev ZJIT):

| Metric | Before | After | Change |
| --- | ---: | ---: | ---: |
| Objects | 1 | 0 | −1 |
| Instructions (YJIT) | 2,924 Ir | 1,993 Ir | −31.8% |
| Time (YJIT) | 0.37 µs | 0.20 µs | −45.8% |
| Time (ZJIT) | 0.56 µs | 0.38 µs | −31.6% |
