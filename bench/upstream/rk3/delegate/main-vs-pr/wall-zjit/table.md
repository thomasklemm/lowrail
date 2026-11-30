Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main b432304e | PR 6bd22a1f | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 2.95 µs | 0.55 µs | −81.5% |
| `parse_cookies_header` | 15.30 µs | 10.29 µs | −33.1% |
| `QueryParser#parse_nested_query` | 15.31 µs | 9.45 µs | −38.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/main-vs-pr/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-base at b432304e8d
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- wall Utils.unescape: −81.5% [−81.6%, −81.2%] with A/A +0.2% [−1.1%, +0.9%] (16012 calls × 30 windows per process), JIT-flat in 90 processes
- wall parse_cookies_header: −33.1% [−33.9%, −32.6%] with A/A +0.4% [−1.0%, +1.3%] (3352 calls × 30 windows per process), JIT-flat in 90 processes
- wall QueryParser#parse_nested_query: −38.8% [−39.6%, −38.3%] with A/A +0.3% [−0.1%, +1.7%] (3168 calls × 30 windows per process), JIT-flat in 90 processes
