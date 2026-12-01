benchmark-ips, Ruby 4.0.10, YJIT, best of 5 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42` | 2.5k i/s | 2.5k i/s | +1.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pm3/body/PM3-ips.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-pm3 at 117167e849
- ips GET /items/42: +1.7% with A/A 0.45% (best base 2.5k / 2.5k, candidate 2.5k), JIT-flat in 15 windows
