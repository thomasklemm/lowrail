---
id: PGP1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, StatementPool / PostgreSQL / SQLite3
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/pg-statement-pool-zero-copy
head: "659b6bd28227d04d935b9fb444edf6cc678e9424"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Replaces PostgreSQLAdapter::StatementPool's duplicated \"#{schema_search_path}-#{sql}\" keys with a single per-search-path nested hash (sharing frozen SQL strings), caches the current PID hash in StatementPool#cache (PG, SQLite3, MySQL2), and removes the double @statements lookup in SQLite3's perform_query. On Ruby 4.0.10 YJIT (10 rounds, 30/30 JIT-flat): prepare_statement (76B) 0.49 -> 0.16 us (-66.7%, A/A -1.0%, 1 -> 0 objs), prepare_statement (1KB) 1.31 -> 0.46 us (-64.2%, A/A +0.0%, 1 -> 0 objs). On Ruby 4.1.0dev master ZJIT (7bc5bc38c7, 10 rounds, 30/30 JIT-flat): prepare_statement (76B) 0.62 -> 0.29 us (-53.7%, A/A -0.0%), prepare_statement (1KB) 1.55 -> 0.64 us (-58.5%, A/A +0.1%). Retained heap memory for a full 1,000-statement PG pool (~500B frozen SQLs): 692.6 KB -> 67.8 KB (-90.2%, -625 KB/connection)."
evidence: [bench/upstream/pgp1/2026-12-21/wall-yjit, bench/upstream/pgp1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60799
state: ready
note: "2026-12-21 (v2 single-index redesign on 659b6bd282): replaced dual-index approach with a single per-search-path hash (cutting retained pool memory from 692.6 KB to 67.8 KB per 1,000-statement connection), added @pid/@pid_cache fast path in StatementPool#cache (all adapters), and eliminated SQLite3 double @statements lookup. Tests: PG 177/177 (incl. hot_compatibility_test, bind_parameter_test, statement_pool_test, postgresql_adapter_test) + SQLite3 25/25, 0F/0E. Adversarial review on 5425c6e8d8 caught Ractor proxy helper in bind_parameter_test.rb, Enumerator alloc in #length, and @pid_cache/@pid write order; all 3 fixed on 659b6bd282 and approved."
ownership: {date: 2026-12-21, checked: ["open PRs naming perform_query, fetch_for, store_for, delete_for, key?, delete, length, each, clear, prepare_statement that change activerecord/lib/active_record/connection_adapters/postgresql/database_statements.rb, activerecord/lib/active_record/connection_adapters/postgresql_adapter.rb, activerecord/lib/active_record/connection_adapters/sqlite3/database_statements.rb, activerecord/lib/active_record/connection_adapters/statement_pool.rb"], hits: ["names key?, changes its file (313 open PRs name it): rails/rails#60195 (PR, open, yorzi): Fix grouped distinct counts for composite primary key models","names key?, changes its file (313 open PRs name it): rails/rails#54018 (PR, open, joshuay03): Merge primary keys and column definition schema queries","names key?, changes its file (313 open PRs name it): rails/rails#60776 (PR, open, thomasklemm): Cache resolved PostgreSQL result types in HashLookupTypeMap","names key?, changes its file (313 open PRs name it): rails/rails#60605 (PR, open, kamipo): Apply an association scope's `limit`/`offset` per record in `preload` and `eager_load`","names delete, changes its file (122 open PRs name it): rails/rails#59890 (PR, open, azmi2409): Fix #59886: Prevent data-modifying CTEs and multiple statements while preventing writes","names delete, changes its file (122 open PRs name it): rails/rails#59815 (PR, open, bdewater-thatch): Add unlogged: option to create_table for PostgreSQL","names delete, changes its file (122 open PRs name it): rails/rails#53487 (PR, open, zvkemp): fix incorrect notification order in raw_execute","names delete, changes its file (122 open PRs name it): rails/rails#48418 (PR, open, nvasilevski): Raise if `exec_insert` and `insert` are used with an unsupported `returning` value","names length, changes its file (40 open PRs name it): rails/rails#57694 (PR, open, Saidbek): Add Arel.array_bind for IN queries as a single array bind"]}
passes:
  - {reviewer: thermos, head: "5425c6e8d8849f6ff518b1937cd19845ae547d0a", date: 2026-12-21, verdict: changes, open: "Ractor proxy in bind_parameter_test.rb#statement_cache, Enumerator alloc in StatementPool#length, and @pid_cache/@pid assignment order; all fixed on 659b6bd282"}
  - {reviewer: thermos, head: "659b6bd28227d04d935b9fb444edf6cc678e9424", date: 2026-12-21, verdict: approve, open: "all 3 findings verified; Ractor, fork, eviction, mutable strings, and memory savings verified"}
  - {reviewer: thomas, head: "659b6bd28227d04d935b9fb444edf6cc678e9424", date: 2026-12-21, verdict: approve, open: "approved opening PGP1 in chat 2026-12-21"}
---

# Avoid copying SQL strings and redundant `StatementPool` lookups

### Motivation / Background

`PostgreSQLAdapter#prepare_statement` calls `sql_key(sql)` on every prepared query, allocating a new `"#{schema_search_path}-#{sql}"` string (copying the full SQL query), performing two `StatementPool` lookups (`key?` followed by `[]`), and retaining duplicated SQL strings in the statement pool. In addition, `StatementPool#cache` hashes `Process.pid` on every lookup across all adapters, and `SQLite3::DatabaseStatements#perform_query` looks up `@statements[intent.processed_sql]` twice per prepared query.

### Detail

- Store PostgreSQL prepared statements in a single per-`search_path` nested hash (`{ search_path => { sql => stmt } }`) in `PostgreSQLAdapter::StatementPool`, sharing already-frozen SQL strings instead of retaining `"#{schema_search_path}-#{sql}"` copies, and look up/store/delete via `fetch_for` / `store_for` / `delete_for`.
- Cache the current PID's hash in `StatementPool#cache` (switching automatically after `fork`) so PostgreSQL, SQLite3, and MySQL2 avoid hashing `Process.pid` on every prepared query.
- Avoid the second `@statements[intent.processed_sql]` lookup in `SQLite3::DatabaseStatements#perform_query`.
- Update `BindParameterTest#statement_cache` and add unit tests for search-path isolation, eviction, `delete_for`, `clear`, `reset`, mutable strings/`Arel::Nodes::SqlLiteral`, and `fork` per-PID isolation.

### Additional information

Time and allocated objects per call (10 rounds of fresh processes on one core, all 30 processes JIT-flat):

| Benchmark | YJIT (Ruby 4.0.10) | ZJIT (Ruby 4.1.0dev) | Objects |
| --- | --- | --- | ---: |
| `prepare_statement` (76 B SQL) | 0.49 → 0.16 µs (−66.7%) | 0.62 → 0.29 µs (−53.7%) | 1 → 0 |
| `prepare_statement` (1 KB SQL) | 1.31 → 0.46 µs (−64.2%) | 1.55 → 0.64 µs (−58.5%) | 1 → 0 |

Retained heap memory (`ObjectSpace.memsize_of_all` delta) for a full 1,000-statement PostgreSQL `StatementPool` with ~500 B frozen SQL strings: **692.6 KB → 67.8 KB (−90.2%, −625 KB per connection)**.
