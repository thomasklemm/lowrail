Objects and Callgrind instructions per call, Ruby 4.1.0dev, no JIT

| | Objects, main b432304e | Objects, pr 6bd22a1f | Instructions, main b432304e | Instructions, pr 6bd22a1f | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 14 | 1 | 32,724 | 8,539 | −73.9% |
| `parse_cookies_header` | 98 | 56 | 161,251 | 115,516 | −28.4% |
| `QueryParser#parse_nested_query` | 105 | 52 | 193,564 | 137,518 | −29.0% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, YJIT

| | Objects, main b432304e | Objects, pr 6bd22a1f | Instructions, main b432304e | Instructions, pr 6bd22a1f | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 14 | 1 | 31,567 | 7,297 | −76.9% |
| `parse_cookies_header` | 98 | 56 | 142,798 | 96,474 | −32.4% |
| `QueryParser#parse_nested_query` | 105 | 52 | 149,935 | 93,043 | −37.9% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main b432304e | Objects, pr 6bd22a1f | Instructions, main b432304e | Instructions, pr 6bd22a1f | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Utils.unescape` | 14 | 1 | 32,459 | 7,474 | −77.0% |
| `parse_cookies_header` | 98 | 56 | 145,506 | 99,832 | −31.4% |
| `QueryParser#parse_nested_query` | 105 | 52 | 153,048 | 96,773 | −36.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rk3/delegate/main-vs-pr/callgrind.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-base at b432304e8d
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rack-pr at 6bd22a1f5c
- interp Utils.unescape: instructions −73.9% with A/A 0.12% (base 32,704 / 32,744, candidate 8,539)
- interp parse_cookies_header: instructions −28.4% with A/A 0.11% (base 161,166 / 161,337, candidate 115,516)
- interp QueryParser#parse_nested_query: instructions −29.0% with A/A 0.11% (base 193,457 / 193,670, candidate 137,518)
- yjit Utils.unescape: instructions −76.9% with A/A 0.44% (base 31,636 / 31,497, candidate 7,297), JIT-flat in 6 windows
- yjit parse_cookies_header: instructions −32.4% with A/A 0.04% (base 142,830 / 142,766, candidate 96,474), JIT-flat in 6 windows
- yjit QueryParser#parse_nested_query: instructions −37.9% with A/A 0.11% (base 149,850 / 150,020, candidate 93,043), JIT-flat in 6 windows
- zjit Utils.unescape: instructions −77.0% with A/A 3.51% (base 33,028 / 31,890, candidate 7,474), JIT-flat in 6 windows
- zjit parse_cookies_header: instructions −31.4% with A/A 0.08% (base 145,449 / 145,563, candidate 99,832), JIT-flat in 6 windows
- zjit QueryParser#parse_nested_query: instructions −36.8% with A/A 0.09% (base 152,981 / 153,115, candidate 96,773), JIT-flat in 6 windows
