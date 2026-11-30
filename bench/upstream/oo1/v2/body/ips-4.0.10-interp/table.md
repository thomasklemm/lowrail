benchmark-ips, Ruby 4.0.10, no JIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 1.75M i/s | 2.11M i/s | +21.1% |
| `view config.asset_host` | 974.2k i/s | 1.14M i/s | +17.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/ips-4.0.10-interp.
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- ips controller config[:allow_forgery_protection]: +21.1% with A/A 0.29% (best base 1.74M / 1.75M, candidate 2.11M)
- ips view config.asset_host: +17.5% with A/A 1.01% (best base 979.2k / 969.3k, candidate 1.14M)
