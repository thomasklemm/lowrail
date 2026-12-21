---
id: PGC1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PostgreSQL cast_result and HashLookupTypeMap
reviewer: "rafaelfranca"
branch: thomasklemm/pg-cast-result-fast-lookup
head: "1895923a007e1995d0ddfdc753854a24db73f254"
base: main
built_on: "544db9a9ab"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Caches resolved non-nil PostgreSQL result types directly by (lookup_key, modifier) in HashLookupTypeMap (sharing @cache with fetch and replacing @result_types on register_type/clear so re-entrant and concurrent writes land only in the discarded map) and adds a single-pass cached_result_type fast path in PostgreSQL cast_result with fallback on any miss. On Ruby 4.0.10 + PostgreSQL 16.16, 10-round YJIT wall CPU (all 30 processes JIT-flat, all 7 A/As contain 0, all 7 intervals exclude 0): fetch_result_type_21cols 10.19 -> 1.85 us (-81.8%, A/A -0.6%), select_all_1col 69.54 -> 67.15 us (-3.6%, A/A -1.0%), select_all_5cols 76.86 -> 72.16 us (-7.0%, A/A -1.3%), select_all_21cols 98.19 -> 83.40 us (-14.8%, A/A -1.0%), find_21cols 125.92 -> 112.57 us (-9.9%, A/A +0.3%), load_20_21cols 231.36 -> 212.31 us (-7.5%, A/A +0.4%), pluck_20 123.50 -> 119.54 us (-2.3%, A/A -0.9%). Allocated objects unchanged on all 7 cases (0, 24, 27, 38, 58, 422, 95)."
evidence: [bench/upstream/pgc1/2026-12-20/wall-yjit, bench/upstream/pgc1/2026-12-20/worst-case-miss.txt, bench/upstream/pgc1/2026-12-19]
rank:
risky: false
pr: 60776
state: closed
note: "2026-12-20 (rafaelfranca CHANGES_REQUESTED follow-up, Thomas approved addressing & replying): pushed follow-up commit 1895923a00 on top of f7b3d22f94 (fast-forward) and replied (issuecomment-7894521660). Routed registered (oid, fmod, '') lookups in fetch through fetch_result_type so both paths share one authoritative @result_types cache; captured result_types = @result_types before @mapping.key? check to prevent concurrent clear poisoning; restricted fetch fast-path to ::String; kept unregistered fallbacks in @cache only so cast_result preserves enum OID discovery; added PG cold/warm and prefilled-fallback enum discovery tests in type_lookup_test.rb plus unit tests in type_map_test.rb (64 runs / 185 assertions / 0F/0E on PG 16). Independent adversarial review approved 1895923a00. 2026-12-20 (rebased onto main 544db9a9ab, head f7b3d22f94): addressed all review findings from 7a5053236e — dropped @generation (eliminating TOCTOU/ABA interleavings A-C), swapped @result_types = Concurrent::Map.new on register_type/clear (reading result_types = @result_types once in fetch_result_type), removed superfluous doc comment sentence, replaced manual while loop with nfields.times + missed flag and kept index name in cold path, updated type_map_test.rb:244. Verification on f7b3d22f94: pgc1_diff_probe.rb (60 lines) identical vs main 544db9a9ab in interp and --yjit; 21 PostgreSQL AR test files (type_map, postgresql_adapter, datatype, enum, domain, array, json, range, numbers, money, money_with_decoder, bytea, bytea_with_decoder, binary_with_decoder, timestamp, date, composite, hstore, uuid, statement_pool, active_schema) 564 runs, 1,608 assertions, 0 failures, 0 errors, 1 skip. Note: script/min-versions unavailable in sandbox (only PG 16.16 installed). 2026-12-20 10-round YJIT wall benchmark (Ruby 4.0.10, Intel Xeon @ 2.00GHz, core 1, bench/upstream/pgc1/2026-12-20/wall-yjit): JIT-flat in all 30 processes, all 7 A/As contain 0, all 7 intervals exclude 0; objects identical across base/cand/base2 (0, 24, 27, 38, 58, 422, 95). Worst-case probe (worst-case-miss.txt, last-col nil-returning OID 1042 on 21 cols, single process, no A/A): 38.01 -> 40.01 objs (+2 objs because dropping @result_type_keys re-allocates [modifier, ''] on repeated nil misses), interp 358.32 -> 314.92 us, YJIT 229.57 -> 256.02 us."
ownership: {date: 2026-12-20, checked: ["open PRs naming cast_result, initialize, fetch_result_type, cached_result_type, register_type, clear that change activerecord/lib/active_record/connection_adapters/postgresql/database_statements.rb, activerecord/lib/active_record/type/hash_lookup_type_map.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "7a5053236eba3b81ab25088362c6729d08818544", date: 2026-12-20, verdict: changes, open: "@generation TOCTOU/ABA interleavings, superfluous comment sentence, commit message wording, while loop/churn — all fixed on f7b3d22f94"}
  - {reviewer: thermos, head: "f7b3d22f94257cac419cc19516c7544562d27cf7", date: 2026-12-20, verdict: approve, open: "all must-fixes resolved; body & 2026-12-20 numbers verified"}
  - {reviewer: thomas, head: "f7b3d22f94257cac419cc19516c7544562d27cf7", date: 2026-12-20, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-20"}
  - {reviewer: thermos, head: "5faa42f53e432d30c347b850d7ae154be743a83e", date: 2026-12-20, verdict: changes, open: "clear-race between @mapping.key? and result_types = @result_types; String subclass eql? — fixed on 1895923a00"}
  - {reviewer: thermos, head: "1895923a007e1995d0ddfdc753854a24db73f254", date: 2026-12-20, verdict: approve, open: "delta confirm approved; clear-race and WeirdStr probes verified; pushed and replied to rafaelfranca"}
  - {reviewer: thomas, head: "1895923a007e1995d0ddfdc753854a24db73f254", date: 2026-12-20, verdict: approve, open: "approved addressing rafaelfranca review, pushing follow-up commit, and replying in chat 2026-12-20"}
---

# Cache resolved PostgreSQL result types in HashLookupTypeMap

PostgreSQL `cast_result` scanned every column twice: first checking `type_map.key?(ftype)` for missing OIDs, then calling `get_oid_type` to look up each column's type through `HashLookupTypeMap#fetch_result_type`, which still hashed `[modifier, ""]` inside a nested `Concurrent::Map`.

This caches resolved non-nil result types directly by `(lookup_key, modifier)` in `HashLookupTypeMap`, sharing the underlying `@cache` entry with `fetch` and replacing `@result_types` on `register_type` and `clear` so re-entrant or concurrent writes land only in the discarded map. `cast_result` scans once with `cached_result_type` when every column hits and falls back to the existing path on any miss.

Time per call (YJIT, Ruby 4.0.10, PostgreSQL 16.16):

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `fetch_result_type` (21 columns) | 10.19 µs | 1.85 µs | −81.8% |
| `select_all` (1 column) | 69.54 µs | 67.15 µs | −3.6% |
| `select_all` (5 columns) | 76.86 µs | 72.16 µs | −7.0% |
| `select_all` (21 columns) | 98.19 µs | 83.40 µs | −14.8% |
| `find` (21 columns) | 125.92 µs | 112.57 µs | −9.9% |
| `limit(20).to_a` (21 columns) | 231.36 µs | 212.31 µs | −7.5% |
| `limit(20).pluck(:id)` | 123.50 µs | 119.54 µs | −2.3% |

Allocated objects per call are unchanged on every case.
