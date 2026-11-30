benchmark-ips, Ruby 4.0.10, no JIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `config[:asset_host]` | 2.23M i/s | 2.62M i/s | +17.8% |
| `config.asset_host` | 1.45M i/s | 1.65M i/s | +13.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/ips-4.0.10-interp.
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- ips config[:asset_host]: +17.8% with A/A 1.39% (best base 2.21M / 2.24M, candidate 2.62M)
- ips config.asset_host: +13.8% with A/A 0.07% (best base 1.45M / 1.45M, candidate 1.65M)
