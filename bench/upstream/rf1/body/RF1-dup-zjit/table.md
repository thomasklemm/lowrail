Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `LookupContext#formats = [:html, :json] * 4` | 2 | 2 | 9,049 | 9,061 | within noise |
| `LookupContext#formats = [:json]` | 2 | 2 | 4,918 | 4,919 | +0.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-dup-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- zjit LookupContext#formats = [:html, :json] * 4: instructions +0.1% with A/A 0.22% (base 9,039 / 9,059, candidate 9,061), JIT-flat in 6 windows: inside the A/A, no claim
- zjit LookupContext#formats = [:json]: instructions +0.0% with A/A 0.01% (base 4,918 / 4,918, candidate 4,919), JIT-flat in 6 windows
