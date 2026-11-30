Time per call, Ruby 4.1.0dev, YJIT, 30 rounds of fresh processes on one core

| | main b432304e | PR 6bd22a1f | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 2.91 µs | 0.55 µs | −81.3% |
| `parse_cookies_header` | 15.08 µs | 9.85 µs | −34.4% |
| `QueryParser#parse_nested_query` | 15.02 µs | 9.16 µs | −39.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/main-vs-pr/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-base at b432304e8d
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- wall Utils.unescape: −81.3% [−81.5%, −81.1%] with A/A +0.3% [−1.1%, +1.8%] (16591 calls × 30 windows per process), JIT-flat in 90 processes
- wall parse_cookies_header: −34.4% [−34.9%, −33.6%] with A/A +0.3% [−1.3%, +1.0%] (3388 calls × 30 windows per process), JIT-flat in 90 processes
- wall QueryParser#parse_nested_query: −39.2% [−39.6%, −38.4%] with A/A −0.6% [−1.3%, +0.1%] (3271 calls × 30 windows per process), JIT-flat in 90 processes
