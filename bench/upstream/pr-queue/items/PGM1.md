---
id: PGM1
repo: ged/ruby-pg
fork: thomasklemm/ruby-pg
kind: perf
area: ext, PG::Connection
reviewer: "larskanis"
branch: thomasklemm/avoid-query-params-stack-memset
head: "558ab306408e16d4b610127cab35b6ac43cfb965"
base: master
built_on: "af3422f653"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Replaces `struct query_params_data paramsData = { this->enc_idx };` with uninitialized declaration + `paramsData.enc_idx = this->enc_idx;` at all 4 parameterized/prepared query entry points in ext/pg_connection.c, eliminating a 4,080-byte stack zero-fill (`rep stosq`) on every query (verified via objdump: 6 -> 2 `rep stos`; Valgrind Memcheck: 0 warnings). Callgrind Ir (Ruby 4.0.10 YJIT, 6/6 JIT-flat): exec_prepared 9,732 -> 9,276 Ir (-4.7%, A/A 1.22%), send_query_prepared 9,924 -> 9,473 Ir (-4.6%, A/A 1.29%), exec_params 10,392 -> 9,877 Ir (-5.0%, A/A 0.00%)."
evidence: [bench/upstream/pgm1/2026-12-21/cg-yjit]
rank:
risky: false
pr: 801
state: ready
note: "2026-12-21: 8-line C diff in ext/pg_connection.c. Verified via objdump -d (6 -> 2 rep stos), Valgrind Memcheck (0 warnings), -Wall -Wextra -Wuninitialized -Wmaybe-uninitialized -O3 (0 warnings), and spec/pg/connection_spec.rb (285/289 pass; 4 unrelated pg_service.conf env failures). Approved by independent adversarial C review."
ownership: {date: 2026-12-21, checked: ["all 12 open PRs on ged/ruby-pg for query_params_data, memory_pool, pg_connection.c"], hits: []}
passes:
  - {reviewer: thermos, head: "558ab306408e16d4b610127cab35b6ac43cfb965", date: 2026-12-21, verdict: approve, open: "verified write-before-read for all 12 struct fields across all 4 entry points and error paths, nParams == 0, conservative GC safety, and -Wuninitialized clean"}
  - {reviewer: thomas, head: "558ab306408e16d4b610127cab35b6ac43cfb965", date: 2026-12-21, verdict: approve, open: "approved implementing and opening PGM1 in chat 2026-12-21"}
---

# Avoid zero-initializing 4 KB `query_params_data` buffer on every query

In `pgconn_sync_exec_params`, `pgconn_sync_exec_prepared`, `pgconn_send_query_params`, and `pgconn_send_query_prepared`, aggregate initialization (`struct query_params_data paramsData = { this->enc_idx };`) forces the compiler to zero-fill the entire 4,080-byte struct on the stack (`rep stosq`) — including the 4,000-byte `memory_pool` scratch buffer — on every parameterized or prepared query.

Every other field read from `paramsData` is already written explicitly by `rb_scan_args`, the caller (`with_types`), or `alloc_query_params` (`heap_pool`, `typecast_heap_chain`, `gc_array`, `values`, `lengths`, `formats`, `types`). Declaring `paramsData` without aggregate initialization and assigning `paramsData.enc_idx = this->enc_idx;` removes all four `rep stosq` zero-fills in `pg_ext.so` (verified with `objdump -d`, Valgrind Memcheck, and `-Wuninitialized`).

Callgrind instructions per call (Ruby 4.0.10, YJIT):

| Benchmark | Before | After | Change |
| --- | ---: | ---: | ---: |
| `exec_prepared` (1 param) | 9,732 Ir | 9,276 Ir | −4.7% |
| `send_query_prepared` (1 param) | 9,924 Ir | 9,473 Ir | −4.6% |
| `exec_params` (1 param) | 10,392 Ir | 9,877 Ir | −5.0% |
