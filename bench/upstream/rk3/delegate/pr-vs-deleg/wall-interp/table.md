Time per call, Ruby 4.1.0dev, no JIT, 30 rounds of fresh processes on one core

| | PR 6bd22a1f | delegation 2efc77de | Change |
| --- | ---: | ---: | ---: |
| `Utils.unescape` | 0.62 µs | 0.65 µs | +4.9% |
| `parse_cookies_header` | 11.78 µs | 12.01 µs | +2.2% |
| `QueryParser#parse_nested_query` | 13.35 µs | 13.29 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/pr-vs-deleg/wall-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-deleg at 2efc77de66
- wall Utils.unescape: +4.9% [+3.6%, +5.8%] with A/A +0.2% [−1.0%, +1.1%] (76159 calls × 30 windows per process)
- wall parse_cookies_header: +2.2% [+1.1%, +3.6%] with A/A −0.1% [−1.3%, +1.0%] (4037 calls × 30 windows per process)
- wall QueryParser#parse_nested_query: −0.0% [−1.3%, +0.9%] with A/A −0.3% [−1.7%, +0.7%] (3634 calls × 30 windows per process): interval includes 0, no claim
