Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 0 | 0 | 5,138 | 3,961 | −22.9% |
| `view config.asset_host` | 0 | 0 | 8,208 | 6,662 | −18.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/cg-master-0d399335b7.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- zjit controller config[:allow_forgery_protection]: instructions −22.9% with A/A 0.00% (base 5,138 / 5,138, candidate 3,961), JIT-flat in 6 windows
- zjit view config.asset_host: instructions −18.8% with A/A 0.00% (base 8,208 / 8,208, candidate 6,662), JIT-flat in 6 windows
