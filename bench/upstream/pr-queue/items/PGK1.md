---
id: PGK1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, ConnectionAdapters / PostgreSQL / QueryCache
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/pg-kwargs-super
head: "7939ef1d6dc4ea12b3da36518e4f0f8e1db70e7c"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "PostgreSQL 17.12, Ruby 4.0.10 interpreter: exec_query SELECT 1 drops from 20 to 19 objects, uncached select_all from 22 to 20, insert returning id from 28 to 26. Same savings with YJIT and ZJIT, and separately on master ZJIT, identical A/A. QueryCache#select_all is shared across adapters. No general latency claim."
evidence: [bench/upstream/pgk1/review, bench/upstream/pgk1/2026-12-21/cg-yjit, bench/upstream/pgk1/2026-12-21/wall-yjit, bench/upstream/pgk1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60805
state: closed
note: >-
  2026-12-21: Thomas via coordinator authorized fast-forward and body after exact-head Opus approval. Pushed 923b9c6 to 7939ef1 via 898aa8f and verified the new body. No comments.
  Keep this in Rails: CRuby still builds a Hash for named-keyword bare super on 4.0.10, preview2, master 9719c12f93 and both live ZS1 and ZSV1 heads (unrelated Symbol block and ivar work), even without a JIT.
  Keep explicit super only in skip_verification?, uncached select_all and _exec_insert. Restored bare super in insert and exec_insert: neither isolated change saves an object. No changes to the busy guard, cache hit or currval fallback.
  329 differential rows identical across base, original, shorthand and final in three modes. min-versions passed on Ruby 3.3.5, both SQLite versions, MySQL and PostgreSQL (same two skips). See review/README.md for 30-round wall controls and exclusions.
  Original five-site change found in pingcrm and casa; the earlier helper numbers and opening approvals apply to 923b9c6 only.
ownership: {date: 2026-12-21, checked: ["open PRs naming select_all, insert, exec_insert, _exec_insert, skip_verification? that change activerecord/lib/active_record/connection_adapters/abstract/query_cache.rb, activerecord/lib/active_record/connection_adapters/postgresql/database_statements.rb, activerecord/lib/active_record/connection_adapters/postgresql_adapter.rb"], hits: ["names select_all, changes its file (7 open PRs name it): rails/rails#60776 (PR, open, thomasklemm): Cache resolved PostgreSQL result types in HashLookupTypeMap","names select_all, changes its file (7 open PRs name it): rails/rails#60605 (PR, open, kamipo): Apply an association scope's `limit`/`offset` per record in `preload` and `eager_load`","names insert, changes its file (73 open PRs name it): rails/rails#59549 (PR, open, williantenfen): Support `ON CONFLICT ... DO SELECT` in `insert_all` - (Psql 19+ only)","names insert, changes its file (73 open PRs name it): rails/rails#48418 (PR, open, nvasilevski): Raise if `exec_insert` and `insert` are used with an unsupported `returning` value","names insert, changes its file (73 open PRs name it): rails/rails#48513 (PR, open, TakuyaKurimoto): Allow insert_all/upsert_all to use an array of models","names insert, changes its file (73 open PRs name it): rails/rails#59890 (PR, open, azmi2409): Fix #59886: Prevent data-modifying CTEs and multiple statements while preventing writes","names insert, changes its file (73 open PRs name it): rails/rails#59815 (PR, open, bdewater-thatch): Add unlogged: option to create_table for PostgreSQL","names insert, changes its file (73 open PRs name it): rails/rails#49842 (PR, open, fatkodima): Support `uuid` type for MariaDB 10.7.0+","names insert, changes its file (73 open PRs name it): rails/rails#53487 (PR, open, zvkemp): fix incorrect notification order in raw_execute"]}
passes:
  - {reviewer: opus, head: "7939ef1d6dc4ea12b3da36518e4f0f8e1db70e7c", orb: T-01a29923-fcdc-7289-9161-f3c8959db178, date: 2026-12-21, verdict: approve, open: "Opus 5.5 T-01a29923-fcdc-7289-9161-f3c8959db178 approved exact code and body for fast-forward after checking Ruby overlap, forwarding and measurements. Initial squash request withdrawn: the follow-ups correct the scope, no force-push."}
  - {reviewer: thermos, head: "923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a", date: 2026-12-21, verdict: approve, open: "all 5 super sites verified against superclass signatures, local mutations, implicit block forwarding, and YARV bytecode"}
  - {reviewer: thomas, head: "923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a", date: 2026-12-21, verdict: approve, open: "approved opening PGK1 in chat 2026-12-21"}
---

# Avoid keyword hash allocations from bare `super` in connection adapters

On PostgreSQL, `exec_query("SELECT 1")` allocates a `Hash` just to forward two keywords in `skip_verification?`. An uncached `select_all` allocates another in the query cache. Both allocations happen even without a JIT.

Pass the same arguments explicitly to `super` in those methods and in PostgreSQL’s `_exec_insert`. Ruby still forwards the block implicitly.

Objects allocated per PostgreSQL query on Ruby 4.0.10 without a JIT:

| Query | Before | After |
| --- | ---: | ---: |
| `exec_query("SELECT 1")` | 20 | 19 |
| `select_all("SELECT 1")` with caching off | 22 | 20 |
| `insert` returning the primary key | 28 | 26 |
