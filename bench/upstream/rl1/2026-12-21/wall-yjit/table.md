Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 3.63 µs | 1.79 µs | within noise |
| `Result#map_rows (20 rows, 13 cols)` | 16.15 µs | 14.29 µs | −12.8% |
| `Rl1Item.limit(20).to_a (SQLite)` | 115.62 µs | 115.88 µs | −1.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/rl1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-rl1 at b83220e6a6
- wall Result#map_rows (1 row, 13 cols): −50.6% [−50.9%, −49.2%] with A/A −1.8% [−6.1%, −0.0%] (5554 calls × 12 windows per process), JIT-flat in 30 processes: A/A interval excludes 0, no claim
- wall Result#map_rows (20 rows, 13 cols): −12.8% [−15.1%, −11.1%] with A/A −0.2% [−5.4%, +2.5%] (1169 calls × 12 windows per process), JIT-flat in 30 processes
- wall Rl1Item.limit(20).to_a (SQLite): −1.1% [−1.8%, −0.3%] with A/A −0.5% [−3.8%, +2.6%] (172 calls × 12 windows per process), JIT-flat in 30 processes
