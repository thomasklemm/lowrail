---
id: PGC1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PostgreSQL cast_result and HashLookupTypeMap
reviewer: ""
branch: thomasklemm/pg-cast-result-fast-lookup
head: "9730a384524482fcd60e0f21a417c9b193b4fce5"
base: main
built_on: "e2123ef5d6"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Caches resolved PostgreSQL result types directly by (lookup_key, modifier) in HashLookupTypeMap (sharing the underlying @cache entry with fetch, guarded against re-entrant register_type/clear via @generation) and adds a single-pass cached_result_type fast path in PostgreSQL cast_result with fallback to the existing cold path on any miss. Zero object delta across all 7 cases (0, 24, 27, 40, 60, 460, 93 objects/call). On Ruby 4.0.10 + PostgreSQL 16.16, Callgrind Ir (system valgrind-3.22.0): fetch_result_type_21cols 112,856/112,824 -> 39,258 (-65.21%, A/A -0.028%), select_all_1col 156,063/156,058 -> 148,399 (-4.91%, A/A -0.004%), select_all_21cols 387,929/387,586 -> 239,816 (-38.15%, A/A -0.089%), find_21cols 543,754/544,092 -> 396,540 (-27.10%, A/A +0.062%), load_20_21cols 1,287,583/1,288,027 -> 1,139,640 (-11.51%, A/A +0.034%), pluck_20 419,974/420,247 -> 412,208 (-1.88%, A/A +0.065%); select_all_5cols 204,398/202,563 -> 167,042 (-17.91%, A/A -0.902% > 0.5%, kept honestly and excluded from PR body table). 4-round wall time (<10 rounds, no formal claim): YJIT JIT-flat in all 12 processes, select_all_21cols 98.28 -> 82.74 us (-14.4% [-17.6%, -11.9%], A/A -0.2%), find_21cols 124.81 -> 109.76 us (-11.6% [-12.6%, -10.7%], A/A +0.2%), load_20_21cols 237.11 -> 216.82 us (-8.6% [-9.1%, -5.7%], A/A -0.9%); interp select_all_21cols 172.94 -> 141.32 us (-19.4%, A/A -2.4%), find_21cols 286.67 -> 252.33 us (-12.1%, A/A +0.5%)."
evidence: [bench/upstream/pgc1/2026-12-19]
rank:
risky: false
pr:
state: built
note: "2026-12-19 (built on main e2123ef5d6, head 9730a38452, NOT pushed): follows up on #59560 (408e6a3e29) and #59558 (0afbc4b871). Verification: pgc1_diff_probe.rb (60 lines: standalone HashLookupTypeMap incl. fetch-before-fetch_result_type, nil/false block returns, raising blocks, re-entrant register_type/clear, mutating *args, key/modifier types, 8-thread x 500 stress STRESS_OK, plus live PG 16.16 0/1/21-col prepared/unprepared, custom ENUM/DOMAIN, unknown OID warnings, mid-connection register_type, type_map.clear) identical vs main in both interpreter and --yjit. 13 PostgreSQL Active Record test files (ARCONN=postgresql): 873 runs, 2,368 assertions, 0 failures, 0 errors, 4 skips. Measurements on Ruby 4.0.10, PostgreSQL 16.16, Intel(R) Xeon(R) CPU @ 2.00GHz (bench/upstream/pgc1/2026-12-19): Callgrind Ir via system valgrind-3.22.0 with --collect-atstart=no --toggle-collect=rb_ary_cycle (sourceware.org unreachable in sandbox; startup brk_overflow_warning=true recorded per row in callgrind-interp.jsonl). select_all_5cols recorded A/A -0.902% (> 0.5%) in the parallel batch and is kept without rerunning and excluded from the PR body table. Wall runs via script/upstream-bench --modes \"\" --with pg --wall 4 --wall-windows 15 --wall-ms 25 (<10 rounds automatic no-claim flag on all rows; YJIT JIT-flat in all 12 processes): YJIT fetch_result_type_21cols 10.50->1.84 us (-82.0%, A/A -0.1%), select_all_1col 68.75->66.99 us (-2.6%, A/A +0.5%), select_all_5cols 76.53->71.88 us (-6.9%, A/A -1.3%), select_all_21cols 98.28->82.74 us (-14.4%, A/A -0.2%), find_21cols 124.81->109.76 us (-11.6%, A/A +0.2%), load_20_21cols 237.11->216.82 us (-8.6%, A/A -0.9%), pluck_20 121.48->118.29 us (-2.9%, A/A -1.8% excludes 0); interp fetch_result_type_21cols 16.89->5.53 us (-67.3%, A/A -2.2% excludes 0), select_all_1col 124.34->115.86 us (-6.8%, A/A +1.0%), select_all_5cols 135.24->123.85 us (-9.1%, A/A -0.7%), select_all_21cols 172.94->141.32 us (-19.4%, A/A -2.4%), find_21cols 286.67->252.33 us (-12.1%, A/A +0.5%), load_20_21cols 500.94->454.33 us (-8.8%, A/A -2.5% excludes 0), pluck_20 314.70->298.65 us (-5.5%, A/A -0.7%). Objects identical across base/cand/base2 on all 7 cases (objects-interp-{base,cand,base2}.txt): 0, 24, 27, 40, 60, 460, 93. Still needs reviewer pass, 10+ round timing on a1.xxlarge (YJIT + ZJIT), and Thomas approval before pushing/opening."
ownership: {date: 2026-12-19, checked: ["open and closed PRs on rails/rails matching cast_result, ByteaMarker, pg_encoder, type_map, HashLookupTypeMap, fetch_result_type"], hits: ["rails/rails#46409 (mochnatiy, open, stale 2024-11-08) stores TypeMap in schema cache; unrelated hot-path lookup", "rails/rails#59560 (thomasklemm, merged 2026-11-03) added HashLookupTypeMap#fetch_result_type", "rails/rails#59558 (thomasklemm, merged 2026-11-03) avoided scratch Arrays in cast_result"]}
passes: []
---

# Cache resolved PostgreSQL result types in HashLookupTypeMap

PostgreSQL `cast_result` scanned every column twice: first checking `type_map.key?(ftype)` for missing OIDs, then calling `get_oid_type` to look up each column's type through `HashLookupTypeMap#fetch_result_type`, which still hashed `[modifier, ""]` inside a nested `Concurrent::Map`.

This caches resolved result types directly by `(lookup_key, modifier)` in `HashLookupTypeMap`, sharing the underlying `@cache` entry with `fetch` and dropping cached entries on `register_type` and `clear` (using a generation counter so re-entrant writes do not leave stale entries). `cast_result` does a single pass with `cached_result_type` when every column hits and falls back to the existing cold path on any miss.

Instructions per call on Ruby 4.0.10 against PostgreSQL 16.16 (Callgrind, A/A within ±0.1%):

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `fetch_result_type` (21 columns) | 112,840 | 39,258 | −65.2% |
| `select_all` (1 column) | 156,061 | 148,399 | −4.9% |
| `select_all` (21 columns) | 387,758 | 239,816 | −38.2% |
| `find` (21 columns) | 543,923 | 396,540 | −27.1% |
| `limit(20).to_a` (21 columns) | 1,287,805 | 1,139,640 | −11.5% |
| `limit(20).pluck(:id)` | 420,111 | 412,208 | −1.9% |

Allocated objects are unchanged on every case (0, 24, 27, 40, 60, 460, and 93 objects per call).
