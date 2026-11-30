Time per call, Ruby 4.1.0dev, no JIT, 30 rounds of fresh processes on one core

| | main b432304e | PR 6bd22a1f | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 3.04 µs | 0.63 µs | −79.4% |
| `parse_cookies_header` | 16.32 µs | 11.60 µs | −28.7% |
| `QueryParser#parse_nested_query` | 19.76 µs | 13.48 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/main-vs-pr/wall-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-base at b432304e8d
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- wall Utils.unescape: −79.4% [−79.6%, −79.2%] with A/A +0.6% [−0.4%, +0.9%] (15657 calls × 30 windows per process)
- wall parse_cookies_header: −28.7% [−29.5%, −28.0%] with A/A +0.6% [−0.7%, +2.2%] (2906 calls × 30 windows per process)
- wall QueryParser#parse_nested_query: −32.0% [−32.5%, −31.5%] with A/A +0.5% [+0.0%, +1.9%] (2334 calls × 30 windows per process): A/A interval excludes 0, no claim
