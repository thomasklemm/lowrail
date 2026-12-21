---
id: PGP1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PostgreSQLAdapter
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/pg-statement-pool-zero-copy
head: "f1c90b73e3086115fe630a9122ff5048a4305cce"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Indexes PostgreSQLAdapter::StatementPool by (search_path, sql) alongside the existing FIFO sql_key cache so prepare_statement cache hits look up the statement name without copying the SQL string or doing two pool lookups. On Ruby 4.0.10 YJIT (10 rounds, 30/30 JIT-flat): prepare_statement (76B) 0.48 -> 0.17 us (-64.9%, A/A +0.6%, 1 -> 0 objs), prepare_statement (1KB) 1.29 -> 0.47 us (-63.5%, A/A +0.6%, 1 -> 0 objs), Item.find(id) 94.67 -> 93.05 us (-1.9%, A/A +0.4%, 45 -> 44 objs). On Ruby 4.1.0dev master ZJIT (7bc5bc38c7, 10 rounds, 30/30 JIT-flat): prepare_statement (76B) 0.63 -> 0.30 us (-52.8%, A/A -0.2%), prepare_statement (1KB) 1.56 -> 0.65 us (-58.3%, A/A -0.2%), Item.find(id) 92.25 -> 91.17 us (-1.1%, A/A +0.8%), where(title:).limit(1).to_a 127.65 -> 126.35 us (-1.6%, A/A +1.8%)."
evidence: [bench/upstream/pgp1/2026-12-21/wall-yjit, bench/upstream/pgp1/2026-12-21/wall-zjit]
rank:
risky: false
pr:
state: reviewed
note: "2026-12-21: 43 lib lines in postgresql_adapter.rb + 67 test lines in statement_pool_test.rb. PG tests: statement_pool_test.rb + bind_parameter_test.rb + postgresql_adapter_test.rb = 166 runs, 440 assertions, 0F/0E. First adversarial review (bef28941ed) caught []= overwrite desync, sql_key collision leak, and mutable String subclass (Arel::Nodes::SqlLiteral) keys; all 3 fixed and covered with regression tests on f1c90b73e3, approved by second review."
ownership: {date: 2026-12-21, checked: ["open PRs naming initialize, fetch_for, store_for, delete, clear, reset, remove_index_entry, clear_index, prepare_statement that change activerecord/lib/active_record/connection_adapters/postgresql_adapter.rb"], hits: ["names initialize, changes its file (84 open PRs name it): rails/rails#57733 (PR, open, da-vinci-noob): Register PostgreSQL vector type","names initialize, changes its file (84 open PRs name it): rails/rails#50156 (PR, open, edwinv): Introduce ActiveRecord:Errors registry for error translations","names initialize, changes its file (84 open PRs name it): rails/rails#53487 (PR, open, zvkemp): fix incorrect notification order in raw_execute","names delete, changes its file (122 open PRs name it): rails/rails#59815 (PR, open, bdewater-thatch): Add unlogged: option to create_table for PostgreSQL"]}
passes:
  - {reviewer: thermos, head: "bef28941edf3b6c9aa47ef3cd93c5485eee041e8", date: 2026-12-21, verdict: changes, open: "direct []= overwrite desync, sql_key collision leak in @by_search_path, and mutable String subclass keys; all fixed on f1c90b73e3"}
  - {reviewer: thermos, head: "f1c90b73e3086115fe630a9122ff5048a4305cce", date: 2026-12-21, verdict: approve, open: "all 3 blocking findings and regression tests verified"}
---

# Avoid copying SQL strings on PostgreSQL prepared statement cache hits

### Motivation / Background

`PostgreSQLAdapter#prepare_statement` calls `sql_key(sql)` on every prepared query, allocating a new `"#{schema_search_path}-#{sql}"` string (copying the full SQL query) and performing two `StatementPool` lookups (`key?` followed by `[]`).

### Detail

- Add a per-PID `(search_path, sql)` index (`fetch_for` / `store_for`) to `PostgreSQLAdapter::StatementPool` alongside the existing FIFO `sql_key` cache, keeping FIFO eviction, `[]=`, `delete`, `clear`, `reset`, and fork per-PID isolation in sync.
- Look up prepared statements via `@statements.fetch_for(search_path, sql)` in `PostgreSQLAdapter#prepare_statement`, only building `sql_key(sql)` on cache misses.
- Add unit tests covering search-path isolation, FIFO eviction, `delete`/`clear`/`reset`, direct `[]=` overwrites, `sql_key` collisions, mutable `String` subclasses, and `fork` per-PID isolation.

### Additional information

Time and allocated objects per call (10 rounds of fresh processes on one core, all 30 processes JIT-flat):

| Benchmark | YJIT (Ruby 4.0.10) | ZJIT (Ruby 4.1.0dev) | Objects |
| --- | --- | --- | ---: |
| `prepare_statement` (76 B SQL) | 0.48 → 0.17 µs (−64.9%) | 0.63 → 0.30 µs (−52.8%) | 1 → 0 |
| `prepare_statement` (1 KB SQL) | 1.29 → 0.47 µs (−63.5%) | 1.56 → 0.65 µs (−58.3%) | 1 → 0 |
| `Item.find(id)` (PostgreSQL) | 94.67 → 93.05 µs (−1.9%) | 92.25 → 91.17 µs (−1.1%) | 45 → 44 |
| `Item.where(title:).limit(1).to_a` | 129.26 → 127.96 µs (within noise) | 127.65 → 126.35 µs (−1.6%) | 80 → 79 |
