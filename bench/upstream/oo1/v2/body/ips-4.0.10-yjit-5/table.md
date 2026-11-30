benchmark-ips, Ruby 4.0.10, YJIT, best of 5 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 2.54M i/s | 2.63M i/s | +3.4% |
| `view config.asset_host` | 1.32M i/s | 1.39M i/s | +5.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/ips-4.0.10-yjit-5.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- ips controller config[:allow_forgery_protection]: +3.4% with A/A 2.13% (best base 2.57M / 2.51M, candidate 2.63M), JIT-flat in 15 windows
- ips view config.asset_host: +5.2% with A/A 2.11% (best base 1.31M / 1.34M, candidate 1.39M), JIT-flat in 15 windows
