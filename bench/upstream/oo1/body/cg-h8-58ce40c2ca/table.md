Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 2,285 | 2,257 | −1.2% |
| `config.asset_host` | 0 | 0 | 3,976 | 3,948 | −0.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/cg-h8-58ce40c2ca.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-28T20:47:05Z HEAD 58ce40c2ca) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-28T20:47:05Z HEAD 58ce40c2ca) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- zjit config[:asset_host]: instructions −1.2% with A/A 0.00% (base 2,285 / 2,285, candidate 2,257), JIT-flat in 6 windows
- zjit config.asset_host: instructions −0.7% with A/A 0.00% (base 3,976 / 3,976, candidate 3,948), JIT-flat in 6 windows
