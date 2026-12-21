Time per call, Ruby 4.0.10, YJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 2.32 µs | 1.27 µs | within noise |
| `Result#map_rows (20 rows, 13 cols)` | 11.75 µs | 10.39 µs | −11.4% |
| `Rl1Item.limit(20).to_a (SQLite)` | 67.44 µs | 64.98 µs | −3.0% |
| `_load_from_sql (last column aliased)` | 5.71 µs | 5.91 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rl1/recheck/yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/head at 79561d7786
- wall Result#map_rows (1 row, 13 cols): −45.3% [−45.8%, −44.8%] with A/A −0.8% [−1.7%, −0.0%] (4157 calls × 6 windows per process), JIT-flat in 90 processes: A/A interval excludes 0, no claim
- wall Result#map_rows (20 rows, 13 cols): −11.4% [−12.2%, −10.8%] with A/A −0.9% [−1.6%, +1.2%] (790 calls × 6 windows per process), JIT-flat in 90 processes
- wall Rl1Item.limit(20).to_a (SQLite): −3.0% [−4.9%, −1.8%] with A/A +0.8% [−1.3%, +2.0%] (148 calls × 6 windows per process), JIT-flat in 90 processes
- wall _load_from_sql (last column aliased): +4.3% [+3.6%, +4.7%] with A/A −1.2% [−2.0%, −0.4%] (1732 calls × 6 windows per process), JIT-flat in 90 processes: A/A interval excludes 0, no claim
