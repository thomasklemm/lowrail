benchmark-ips, Ruby 4.0.10, YJIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `config[:asset_host]` | 3.67M i/s | 3.74M i/s | +2.0% |
| `config.asset_host` | 2.02M i/s | 2.05M i/s | +1.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/ips-4.0.10-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- ips config[:asset_host]: +2.0% with A/A 1.25% (best base 3.69M / 3.64M, candidate 3.74M), JIT-flat in 9 windows
- ips config.asset_host: +1.5% with A/A 0.69% (best base 2.01M / 2.03M, candidate 2.05M), JIT-flat in 9 windows
