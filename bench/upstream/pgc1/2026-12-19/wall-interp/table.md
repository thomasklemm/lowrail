Time per call, Ruby 4.0.10, no JIT, 4 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `fetch_result_type_21cols` | 16.89 µs | 5.53 µs | within noise |
| `select_all_1col` | 124.34 µs | 115.86 µs | within noise |
| `select_all_5cols` | 135.24 µs | 123.85 µs | within noise |
| `select_all_21cols` | 172.94 µs | 141.32 µs | within noise |
| `find_21cols` | 286.67 µs | 252.33 µs | within noise |
| `load_20_21cols` | 500.94 µs | 454.33 µs | within noise |
| `pluck_20` | 314.70 µs | 298.65 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgc1/2026-12-19/wall-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at e2123ef5d6
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgc1 at e2123ef5d6 (dirty)
- wall fetch_result_type_21cols: −67.3% [−67.5%, −67.0%] with A/A −2.2% [−9.3%, −1.3%] (1449 calls × 15 windows per process): A/A interval excludes 0, no claim
- wall select_all_1col: −6.8% [−7.2%, −6.8%] with A/A +1.0% [−4.1%, +1.9%] (204 calls × 15 windows per process): fewer than 10 rounds, no claim
- wall select_all_5cols: −9.1% [−9.6%, −8.3%] with A/A −0.7% [−3.1%, +2.1%] (185 calls × 15 windows per process): fewer than 10 rounds, no claim
- wall select_all_21cols: −19.4% [−19.8%, −17.9%] with A/A −2.4% [−3.5%, +1.0%] (146 calls × 15 windows per process): fewer than 10 rounds, no claim
- wall find_21cols: −12.1% [−13.2%, −10.0%] with A/A +0.5% [−0.7%, +3.6%] (85 calls × 15 windows per process): fewer than 10 rounds, no claim
- wall load_20_21cols: −8.8% [−9.7%, −8.7%] with A/A −2.5% [−4.8%, −1.0%] (41 calls × 15 windows per process): A/A interval excludes 0, no claim
- wall pluck_20: −5.5% [−6.5%, −3.4%] with A/A −0.7% [−2.6%, +1.7%] (59 calls × 15 windows per process): fewer than 10 rounds, no claim
