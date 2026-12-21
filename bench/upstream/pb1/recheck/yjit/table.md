Time per call, Ruby 4.0.10, YJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `one` | 1.88 µs | 1.40 µs | −25.3% |
| `two` | 3.30 µs | 2.78 µs | −16.1% |
| `five` | 8.04 µs | 7.44 µs | −7.2% |
| `where` | 4.85 µs | 4.57 µs | −5.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pb1/recheck/yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/rails at 5b8929ba67
- wall one: −25.3% [−25.9%, −24.6%] with A/A −0.4% [−1.1%, +0.1%] (4115 calls × 12 windows per process), JIT-flat in 90 processes
- wall two: −16.1% [−16.8%, −14.8%] with A/A −0.4% [−1.2%, +0.1%] (2195 calls × 12 windows per process), JIT-flat in 90 processes
- wall five: −7.2% [−8.0%, −6.8%] with A/A −0.6% [−1.2%, +0.1%] (962 calls × 12 windows per process), JIT-flat in 90 processes
- wall where: −5.2% [−5.9%, −4.8%] with A/A −0.6% [−1.2%, +0.0%] (1487 calls × 12 windows per process), JIT-flat in 90 processes
