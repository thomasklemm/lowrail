Time per call, Ruby 4.1.0dev, YJIT, 30 rounds of fresh processes on one core

| | PR 6bd22a1f | delegation 2efc77de | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 0.55 µs | 0.55 µs | within noise |
| `parse_cookies_header` | 9.90 µs | 10.02 µs | within noise |
| `QueryParser#parse_nested_query` | 9.19 µs | 9.17 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/pr-vs-deleg/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-deleg at 2efc77de66
- wall Utils.unescape: +0.2% [−1.0%, +1.0%] with A/A −0.2% [−1.2%, +0.4%] (88295 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall parse_cookies_header: +1.4% [−0.0%, +2.0%] with A/A −1.0% [−1.7%, +0.9%] (4892 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall QueryParser#parse_nested_query: +0.4% [−0.5%, +1.3%] with A/A −0.5% [−1.4%, +0.4%] (5334 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
