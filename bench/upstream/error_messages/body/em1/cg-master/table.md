Objects and Callgrind instructions per call, Ruby 4.1.0dev, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `full_messages` | 651 | 594 | 2,661,669 | 2,401,129 | −9.8% |
| `full_messages, fallbacks` | 807 | 747 | 3,190,593 | 2,887,626 | −9.5% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `full_messages` | 651 | 594 | 1,484,889 | 1,352,425 | −8.9% |
| `full_messages, fallbacks` | 807 | 747 | 1,804,256 | 1,634,152 | −9.4% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `full_messages` | 651 | 594 | 1,710,951 | 1,559,116 | −8.9% |
| `full_messages, fallbacks` | 807 | 747 | 2,067,230 | 1,830,165 | −11.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/error_messages/body/em1/cg-master.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-branch at 033a4e7f27
- interp full_messages: instructions −9.8% with A/A 0.07% (base 2,662,554 / 2,660,783, candidate 2,401,129)
- interp full_messages, fallbacks: instructions −9.5% with A/A 0.01% (base 3,190,463 / 3,190,723, candidate 2,887,626)
- yjit full_messages: instructions −8.9% with A/A 0.28% (base 1,486,988 / 1,482,791, candidate 1,352,425), JIT-flat in 6 windows
- yjit full_messages, fallbacks: instructions −9.4% with A/A 0.34% (base 1,801,220 / 1,807,292, candidate 1,634,152), JIT-flat in 6 windows
- zjit full_messages: instructions −8.9% with A/A 0.02% (base 1,711,118 / 1,710,784, candidate 1,559,116), JIT-flat in 6 windows
- zjit full_messages, fallbacks: instructions −11.5% with A/A 0.03% (base 2,067,512 / 2,066,947, candidate 1,830,165), JIT-flat in 6 windows
