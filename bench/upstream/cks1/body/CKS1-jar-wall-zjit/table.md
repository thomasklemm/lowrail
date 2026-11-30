Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `session cookie (encrypted)` | 15.49 µs | 14.33 µs | −7.8% |
| `cookies.signed[]= with options` | 21.58 µs | 20.98 µs | −2.7% |
| `cookies.permanent.signed[]=` | 14.72 µs | 14.12 µs | −3.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cks1/body/CKS1-jar-wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-cks1 at 18cf5776de
- wall session cookie (encrypted): −7.8% [−9.0%, −7.1%] with A/A −0.7% [−2.0%, +1.0%] (3051 calls × 30 windows per process), JIT-flat in 90 processes
- wall cookies.signed[]= with options: −2.7% [−3.9%, −1.9%] with A/A −0.4% [−1.6%, +0.3%] (2221 calls × 30 windows per process), JIT-flat in 90 processes
- wall cookies.permanent.signed[]=: −3.7% [−4.9%, −2.6%] with A/A +0.3% [−1.0%, +1.0%] (3037 calls × 30 windows per process), JIT-flat in 90 processes
