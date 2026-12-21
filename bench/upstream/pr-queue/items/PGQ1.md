---
id: PGQ1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PostgreSQLAdapter
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/pg-quote-string-fast-path
head: "79348d59f3e5a70302fdc33dca8f171a95c7ee3f"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Calls connection.escape(s) directly under @lock.synchronize in PostgreSQL::Quoting#quote_string when @verified && !@needs_reconnect && @raw_connection, falling back to with_raw_connection on StandardError for error translation (NullByteError, ConnectionNotEstablished) and retries. On Ruby 4.1.0dev master ZJIT (7bc5bc38c7), 10-round wall CPU (30/30 JIT-flat): quote_string (plain) 0.91 -> 0.71 us (-21.2%, A/A -2.5%, 3 -> 2 objs), quote_string (escaped) 0.94 -> 0.76 us (-20.3%, A/A -2.9%, 3 -> 2 objs), quote (plain String) 1.16 -> 1.04 us (-10.4%, A/A -3.5%, 4 -> 3 objs), where unprepared (3 string binds) 69 -> 66 objs (wall within noise), insert_all SQL (20 rows x 3 strings) 466 -> 406 objs (-60 objs, wall within noise)."
evidence: [bench/upstream/pgq1/2026-12-20/wall-zjit]
rank:
risky: false
pr:
state: held
note: "2026-12-21 held: after adding @lock.synchronize to fix the reconnect!/reset! and ConcurrentUseCheck race (79348d59f3), isolated quote_string is -21.2% (3 -> 2 objs), but end-to-end where (+0.4%) and 20-row insert_all (+0.0%, 466 -> 406 objs) wall time on ZJIT are within noise; default PostgreSQL uses prepared_statements: true, so duplicating @verified && !@needs_reconnect from with_raw_connection is not worth opening upstream. 2026-12-20: 10 lib lines in postgresql/quoting.rb + 3 tests in quoting_test.rb; 251/251 PG tests green; approved by adversarial review on 79348d59f3."
ownership: {date: 2026-12-20, checked: ["open PRs naming quote_string that change activerecord/lib/active_record/connection_adapters/postgresql/quoting.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "e14ad6aa2576a034f6c262d88f8e374664f4d249", date: 2026-12-20, verdict: changes, open: "bypassed @lock.synchronize (reconnect!/reset! race + ConcurrentUseCheck) and NullByteError test did not guarantee @conn.verified?; fixed on 79348d59f3"}
  - {reviewer: thermos, head: "79348d59f3e5a70302fdc33dca8f171a95c7ee3f", date: 2026-12-20, verdict: approve, open: "lock safety, error fallback, lifecycle parity and tests verified"}
---

# Avoid `with_raw_connection` overhead in `PostgreSQLAdapter#quote_string`

`PostgreSQL::Quoting#quote_string` goes through `with_raw_connection` on every string escape, checking connection readiness and allocating a `RetryBudget` even when the connection is already verified and does not need a reconnect.

When `@verified && !@needs_reconnect && (connection = @raw_connection)`, this calls `connection.escape(s)` directly under `@lock.synchronize`. Any `StandardError` falls back to `with_raw_connection(allow_retry: true, materialize_transactions: false)` so error translation (such as `ActiveRecord::NullByteError` and `ActiveRecord::ConnectionNotEstablished`), connection downgrading, and retries behave as before.

Time and allocated objects per call (ZJIT, Ruby 4.1.0dev `7bc5bc38c7`):

| | Before | After | Change | Objects |
| --- | ---: | ---: | ---: | ---: |
| `quote_string` (plain) | 0.91 µs | 0.71 µs | −21.2% | 3 → 2 |
| `quote_string` (escaped) | 0.94 µs | 0.76 µs | −20.3% | 3 → 2 |
| `quote` (plain String) | 1.16 µs | 1.04 µs | −10.4% | 4 → 3 |
| `insert_all` SQL (20 rows × 3 strings) | 157.51 µs | 157.54 µs | within noise | 466 → 406 |
