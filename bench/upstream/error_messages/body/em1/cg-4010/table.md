Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `full_messages` | 651 | 594 | 2,639,284 | 2,369,786 | −10.2% |
| `full_messages, fallbacks` | 840 | 783 | 3,203,895 | 2,898,878 | −9.5% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `full_messages` | 651 | 594 | 1,459,619 | 1,320,292 | −9.5% |
| `full_messages, fallbacks` | 840 | 783 | 1,828,645 | 1,662,652 | −9.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/error_messages/body/em1/cg-4010.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-branch at 033a4e7f27
- interp full_messages: instructions −10.2% with A/A 0.08% (base 2,640,276 / 2,638,293, candidate 2,369,786)
- interp full_messages, fallbacks: instructions −9.5% with A/A 0.09% (base 3,202,387 / 3,205,402, candidate 2,898,878)
- yjit full_messages: instructions −9.5% with A/A 0.25% (base 1,457,791 / 1,461,447, candidate 1,320,292), JIT-flat in 6 windows
- yjit full_messages, fallbacks: instructions −9.1% with A/A 0.01% (base 1,828,565 / 1,828,724, candidate 1,662,652), JIT-flat in 6 windows
