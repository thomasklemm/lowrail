Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `quote_string (plain)` | 0.91 µs | 0.71 µs | −21.2% |
| `quote_string (escaped)` | 0.94 µs | 0.76 µs | −20.3% |
| `quote (plain String)` | 1.16 µs | 1.04 µs | −10.4% |
| `where unprepared (3 string binds)` | 19.13 µs | 19.25 µs | within noise |
| `insert_all SQL (20 rows x 3 strings)` | 157.51 µs | 157.54 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgq1/2026-12-20/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgq1 at 79348d59f3
- wall quote_string (plain): −21.2% [−22.4%, −18.2%] with A/A −2.5% [−5.3%, +0.7%] (18789 calls × 12 windows per process), JIT-flat in 30 processes
- wall quote_string (escaped): −20.3% [−21.0%, −17.2%] with A/A −2.9% [−5.5%, +0.9%] (18792 calls × 12 windows per process), JIT-flat in 30 processes
- wall quote (plain String): −10.4% [−11.2%, −5.0%] with A/A −3.5% [−9.9%, +1.4%] (15486 calls × 12 windows per process), JIT-flat in 30 processes
- wall where unprepared (3 string binds): +0.4% [−1.6%, +0.9%] with A/A −3.0% [−5.8%, +0.2%] (988 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall insert_all SQL (20 rows x 3 strings): +0.0% [−2.5%, +2.8%] with A/A −2.7% [−5.1%, +0.1%] (115 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
