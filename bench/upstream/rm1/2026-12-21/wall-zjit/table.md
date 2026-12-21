Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `where.merge(where)` | 5.28 µs | 4.05 µs | −21.9% |
| `where.merge(all)` | 3.31 µs | 1.82 µs | −44.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/rm1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-rm1 at 271559961b
- wall where.merge(where): −21.9% [−24.2%, −18.4%] with A/A +1.0% [−4.0%, +4.8%] (4049 calls × 12 windows per process), JIT-flat in 30 processes
- wall where.merge(all): −44.0% [−45.7%, −43.0%] with A/A +3.3% [−3.8%, +5.3%] (6193 calls × 12 windows per process), JIT-flat in 30 processes
