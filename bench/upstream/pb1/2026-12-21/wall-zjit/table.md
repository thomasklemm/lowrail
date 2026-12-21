Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `expand_from_hash (1 key)` | 1.93 µs | 1.71 µs | −11.9% |
| `expand_from_hash (2 keys)` | 3.66 µs | 3.29 µs | −9.9% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pb1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pb1 at 345cb510db
- wall expand_from_hash (1 key): −11.9% [−12.4%, −10.4%] with A/A −0.4% [−4.1%, +2.1%] (9611 calls × 12 windows per process), JIT-flat in 30 processes
- wall expand_from_hash (2 keys): −9.9% [−10.6%, −8.2%] with A/A −2.1% [−4.5%, +1.1%] (3469 calls × 12 windows per process), JIT-flat in 30 processes
