benchmark-ips, Ruby 4.1.0dev, ZJIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `config[:asset_host]` | 1.90M i/s | 2.89M i/s | not JIT-flat, no claim |
| `config.asset_host` | 1.25M i/s | 1.74M i/s | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/ips-master-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- ips config[:asset_host]: +52.2% with A/A 2.90% (best base 1.87M / 1.92M, candidate 2.89M): not JIT-flat (r1 base compiled_iseq_count +1, r1 base compiled_side_exit_count +17, r1 candidate compiled_iseq_count +1, …), no claim
- ips config.asset_host: +39.6% with A/A 4.49% (best base 1.22M / 1.28M, candidate 1.74M): not JIT-flat (r1 base compiled_iseq_count +1, r1 base compiled_side_exit_count +17, r1 candidate compiled_iseq_count +1, …), no claim
