Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `skip_verification?` | 0.56 µs | 0.38 µs | −31.6% |
| `select_all (uncached)` | 62.51 µs | 62.34 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgk1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgk1 at 923b9c6a50
- wall skip_verification?: −31.6% [−31.8%, −31.4%] with A/A −0.0% [−0.5%, +0.4%] (34740 calls × 12 windows per process), JIT-flat in 30 processes
- wall select_all (uncached): −0.2% [−1.4%, +0.2%] with A/A −0.9% [−1.7%, +2.2%] (281 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
