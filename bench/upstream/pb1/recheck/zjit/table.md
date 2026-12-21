Time per call, Ruby 4.0.10, ZJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `one` | 3.15 µs | 2.90 µs | −7.6% |
| `two` | 6.32 µs | 6.00 µs | −4.5% |
| `five` | 16.23 µs | 15.89 µs | −2.2% |
| `where` | 7.04 µs | 6.81 µs | −3.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pb1/recheck/zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/rails at 5b8929ba67
- wall one: −7.6% [−8.5%, −7.0%] with A/A +0.1% [−1.4%, +0.9%] (2578 calls × 12 windows per process), JIT-flat in 90 processes
- wall two: −4.5% [−4.9%, −3.8%] with A/A −0.7% [−1.3%, +0.9%] (1283 calls × 12 windows per process), JIT-flat in 90 processes
- wall five: −2.2% [−3.1%, −1.4%] with A/A −0.0% [−1.5%, +1.4%] (487 calls × 12 windows per process), JIT-flat in 90 processes
- wall where: −3.2% [−4.1%, −2.5%] with A/A −0.2% [−1.9%, +0.8%] (1113 calls × 12 windows per process), JIT-flat in 90 processes
