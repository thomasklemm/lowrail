Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | PR 6bd22a1f | delegation 2efc77de | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 0.55 µs | 0.56 µs | +2.4% |
| `parse_cookies_header` | 10.35 µs | 10.39 µs | +1.0% |
| `QueryParser#parse_nested_query` | 9.34 µs | 9.47 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/pr-vs-deleg/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-deleg at 2efc77de66
- wall Utils.unescape: +2.4% [+1.6%, +3.0%] with A/A −1.1% [−1.7%, +0.1%] (86684 calls × 30 windows per process), JIT-flat in 90 processes
- wall parse_cookies_header: +1.0% [+0.0%, +1.5%] with A/A −0.8% [−1.6%, +0.8%] (4739 calls × 30 windows per process), JIT-flat in 90 processes
- wall QueryParser#parse_nested_query: +0.9% [−0.0%, +1.9%] with A/A −0.7% [−1.5%, +0.6%] (5231 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
