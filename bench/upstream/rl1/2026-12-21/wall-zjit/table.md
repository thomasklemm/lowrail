Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 3.77 µs | 1.69 µs | −55.0% |
| `Result#map_rows (20 rows, 13 cols)` | 13.45 µs | 10.74 µs | −16.7% |
| `Rl1Item.limit(20).to_a (SQLite)` | 105.33 µs | 102.56 µs | −1.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/rl1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-rl1 at b83220e6a6
- wall Result#map_rows (1 row, 13 cols): −55.0% [−55.6%, −54.4%] with A/A +0.5% [−1.6%, +3.0%] (4330 calls × 12 windows per process), JIT-flat in 30 processes
- wall Result#map_rows (20 rows, 13 cols): −16.7% [−20.4%, −15.2%] with A/A +0.9% [−4.3%, +5.1%] (1211 calls × 12 windows per process), JIT-flat in 30 processes
- wall Rl1Item.limit(20).to_a (SQLite): −1.6% [−4.4%, −0.4%] with A/A +1.3% [−4.7%, +3.3%] (182 calls × 12 windows per process), JIT-flat in 30 processes
