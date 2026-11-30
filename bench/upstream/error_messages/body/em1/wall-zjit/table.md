Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `full_messages` | 135.98 µs | 124.88 µs | −8.5% |
| `full_messages, fallbacks` | 174.78 µs | 157.75 µs | −9.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/error_messages/body/em1/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-branch at c2b3e2a970
- wall full_messages: −8.5% [−9.0%, −7.8%] with A/A −0.3% [−1.5%, +0.5%] (341 calls × 30 windows per process), JIT-flat in 90 processes
- wall full_messages, fallbacks: −9.8% [−10.5%, −9.0%] with A/A −0.4% [−1.1%, +0.4%] (251 calls × 30 windows per process), JIT-flat in 90 processes
