Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `fetch_result_type_21cols` | 10.19 µs | 1.85 µs | −81.8% |
| `select_all_1col` | 69.54 µs | 67.15 µs | −3.6% |
| `select_all_5cols` | 76.86 µs | 72.16 µs | −7.0% |
| `select_all_21cols` | 98.19 µs | 83.40 µs | −14.8% |
| `find_21cols` | 125.92 µs | 112.57 µs | −9.9% |
| `load_20_21cols` | 231.36 µs | 212.31 µs | −7.5% |
| `pluck_20` | 123.50 µs | 119.54 µs | −2.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgc1/2026-12-20/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 544db9a9ab
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgc1 at f7b3d22f94
- wall fetch_result_type_21cols: −81.8% [−82.0%, −81.7%] with A/A −0.6% [−2.3%, +0.7%] (2463 calls × 15 windows per process), JIT-flat in 30 processes
- wall select_all_1col: −3.6% [−5.2%, −2.7%] with A/A −1.0% [−2.0%, +0.1%] (342 calls × 15 windows per process), JIT-flat in 30 processes
- wall select_all_5cols: −7.0% [−7.6%, −5.6%] with A/A −1.3% [−2.0%, +1.1%] (302 calls × 15 windows per process), JIT-flat in 30 processes
- wall select_all_21cols: −14.8% [−16.3%, −13.7%] with A/A −1.0% [−2.4%, +0.7%] (240 calls × 15 windows per process), JIT-flat in 30 processes
- wall find_21cols: −9.9% [−11.1%, −9.1%] with A/A +0.3% [−1.2%, +0.6%] (187 calls × 15 windows per process), JIT-flat in 30 processes
- wall load_20_21cols: −7.5% [−8.9%, −6.7%] with A/A +0.4% [−2.7%, +1.8%] (102 calls × 15 windows per process), JIT-flat in 30 processes
- wall pluck_20: −2.3% [−3.7%, −1.6%] with A/A −0.9% [−1.9%, +0.6%] (192 calls × 15 windows per process), JIT-flat in 30 processes
