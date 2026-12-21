Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `one` | 1.63 µs | 1.34 µs | −17.6% |
| `two` | 2.81 µs | 2.40 µs | −14.5% |
| `five` | 7.07 µs | 6.47 µs | −7.9% |
| `where` | 4.27 µs | 3.98 µs | −6.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pb1/recheck/master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-21T15:45:43Z master a8a0fb5498) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-21T15:45:43Z master a8a0fb5498) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/rails at 5b8929ba67
- wall one: −17.6% [−19.4%, −16.3%] with A/A −0.2% [−1.2%, +1.1%] (4784 calls × 12 windows per process), JIT-flat in 90 processes
- wall two: −14.5% [−15.9%, −13.3%] with A/A +0.1% [−0.7%, +1.8%] (2814 calls × 12 windows per process), JIT-flat in 90 processes
- wall five: −7.9% [−9.6%, −7.2%] with A/A +0.4% [−1.1%, +1.7%] (1129 calls × 12 windows per process), JIT-flat in 90 processes
- wall where: −6.4% [−7.5%, −5.4%] with A/A +0.3% [−1.6%, +1.5%] (1867 calls × 12 windows per process), JIT-flat in 90 processes
