benchmark-ips, Ruby 4.0.10, ZJIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 1.46M i/s | 2.04M i/s | +39.5% |
| `view config.asset_host` | 891.5k i/s | 1.15M i/s | +28.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/ips-4.0.10-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- ips controller config[:allow_forgery_protection]: +39.5% with A/A 0.07% (best base 1.46M / 1.46M, candidate 2.04M), JIT-flat in 9 windows
- ips view config.asset_host: +28.7% with A/A 0.34% (best base 893.0k / 890.0k, candidate 1.15M), JIT-flat in 9 windows
