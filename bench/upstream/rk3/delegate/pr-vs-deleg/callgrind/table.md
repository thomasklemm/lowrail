Objects and Callgrind instructions per call, Ruby 4.1.0dev, no JIT

| | Objects, pr 6bd22a1f | Objects, delegation 2efc77de | Instructions, pr 6bd22a1f | Instructions, delegation 2efc77de | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 1 | 1 | 8,539 | 8,812 | +3.2% |
| `parse_cookies_header` | 56 | 56 | 115,562 | 118,484 | +2.5% |
| `QueryParser#parse_nested_query` | 52 | 52 | 137,296 | 137,484 | +0.1% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, YJIT

| | Objects, pr 6bd22a1f | Objects, delegation 2efc77de | Instructions, pr 6bd22a1f | Instructions, delegation 2efc77de | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 1 | 1 | 7,297 | 7,342 | +0.6% |
| `parse_cookies_header` | 56 | 56 | 96,576 | 97,061 | +0.5% |
| `QueryParser#parse_nested_query` | 52 | 52 | 92,904 | 92,900 | within noise |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, pr 6bd22a1f | Objects, delegation 2efc77de | Instructions, pr 6bd22a1f | Instructions, delegation 2efc77de | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 1 | 1 | 7,474 | 7,507 | +0.4% |
| `parse_cookies_header` | 56 | 56 | 99,970 | 100,502 | +0.5% |
| `QueryParser#parse_nested_query` | 52 | 52 | 96,851 | 96,549 | −0.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/pr-vs-deleg/callgrind.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-deleg at 2efc77de66
- interp Utils.unescape: instructions +3.2% with A/A 0.00% (base 8,539 / 8,539, candidate 8,812)
- interp parse_cookies_header: instructions +2.5% with A/A 0.06% (base 115,594 / 115,530, candidate 118,484)
- interp QueryParser#parse_nested_query: instructions +0.1% with A/A 0.02% (base 137,308 / 137,284, candidate 137,484)
- yjit Utils.unescape: instructions +0.6% with A/A 0.00% (base 7,297 / 7,297, candidate 7,342), JIT-flat in 6 windows
- yjit parse_cookies_header: instructions +0.5% with A/A 0.25% (base 96,699 / 96,454, candidate 97,061), JIT-flat in 6 windows
- yjit QueryParser#parse_nested_query: instructions −0.0% with A/A 0.06% (base 92,933 / 92,876, candidate 92,900), JIT-flat in 6 windows: inside the A/A, no claim
- zjit Utils.unescape: instructions +0.4% with A/A 0.00% (base 7,474 / 7,474, candidate 7,507), JIT-flat in 6 windows
- zjit parse_cookies_header: instructions +0.5% with A/A 0.19% (base 100,066 / 99,874, candidate 100,502), JIT-flat in 6 windows
- zjit QueryParser#parse_nested_query: instructions −0.3% with A/A 0.17% (base 96,769 / 96,932, candidate 96,549), JIT-flat in 6 windows
