Time per call, Ruby 4.0.10, YJIT, 4 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `fetch_result_type_21cols` | 10.50 µs | 1.84 µs | within noise |
| `select_all_1col` | 68.75 µs | 66.99 µs | within noise |
| `select_all_5cols` | 76.53 µs | 71.88 µs | within noise |
| `select_all_21cols` | 98.28 µs | 82.74 µs | within noise |
| `find_21cols` | 124.81 µs | 109.76 µs | within noise |
| `load_20_21cols` | 237.11 µs | 216.82 µs | within noise |
| `pluck_20` | 121.48 µs | 118.29 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgc1/2026-12-19/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at e2123ef5d6
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgc1 at e2123ef5d6 (dirty)
- wall fetch_result_type_21cols: −82.0% [−83.0%, −81.8%] with A/A −0.1% [−10.5%, +13.2%] (2420 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall select_all_1col: −2.6% [−3.1%, −2.2%] with A/A +0.5% [−2.5%, +3.0%] (343 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall select_all_5cols: −6.9% [−7.9%, −3.7%] with A/A −1.3% [−2.3%, +3.4%] (314 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall select_all_21cols: −14.4% [−17.6%, −11.9%] with A/A −0.2% [−4.2%, +3.8%] (190 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall find_21cols: −11.6% [−12.6%, −10.7%] with A/A +0.2% [−2.3%, +2.0%] (189 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall load_20_21cols: −8.6% [−9.1%, −5.7%] with A/A −0.9% [−2.2%, +4.4%] (102 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall pluck_20: −2.9% [−3.7%, −1.8%] with A/A −1.8% [−2.5%, −0.2%] (191 calls × 15 windows per process), JIT-flat in 12 processes: A/A interval excludes 0, no claim
