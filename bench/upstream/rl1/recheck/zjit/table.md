Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 2.48 µs | 1.21 µs | −51.0% |
| `Result#map_rows (20 rows, 13 cols)` | 8.61 µs | 7.18 µs | −16.9% |
| `Rl1Item.limit(20).to_a (SQLite)` | 61.76 µs | 59.75 µs | −1.8% |
| `_load_from_sql (last column aliased)` | 5.48 µs | 5.65 µs | +3.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rl1/recheck/zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/head at 79561d7786
- wall Result#map_rows (1 row, 13 cols): −51.0% [−51.5%, −50.6%] with A/A +0.0% [−0.5%, +0.9%] (3974 calls × 6 windows per process), JIT-flat in 90 processes
- wall Result#map_rows (20 rows, 13 cols): −16.9% [−17.2%, −16.2%] with A/A +0.1% [−0.8%, +0.9%] (1134 calls × 6 windows per process), JIT-flat in 90 processes
- wall Rl1Item.limit(20).to_a (SQLite): −1.8% [−3.7%, −1.0%] with A/A +0.9% [−0.3%, +1.9%] (148 calls × 6 windows per process), JIT-flat in 90 processes
- wall _load_from_sql (last column aliased): +3.3% [+2.4%, +3.6%] with A/A +0.1% [−1.0%, +0.6%] (906 calls × 6 windows per process), JIT-flat in 90 processes
