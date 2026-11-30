benchmark-ips, Ruby 4.1.0dev, ZJIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 1.44M i/s | 2.11M i/s | not JIT-flat, no claim |
| `view config.asset_host` | 853.5k i/s | 1.14M i/s | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/ips-master-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- ips controller config[:allow_forgery_protection]: +46.3% with A/A 1.04% (best base 1.43M / 1.45M, candidate 2.11M): not JIT-flat (r1 base compiled_iseq_count +1, r1 base compiled_side_exit_count +17, r1 candidate compiled_iseq_count +1, …), no claim
- ips view config.asset_host: +33.6% with A/A 1.34% (best base 859.2k / 847.7k, candidate 1.14M): not JIT-flat (r1 base compiled_iseq_count +1, r1 base compiled_side_exit_count +17, r1 candidate compiled_iseq_count +1, …), no claim
