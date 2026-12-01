benchmark-ips, Ruby 4.0.10, YJIT, best of 5 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `consumes?` | 1.45M i/s | 1.58M i/s | +9.1% |
| `emitting?` | 868.2k i/s | 907.9k i/s | +4.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pm3/body/PM3-ips-gated.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-pm3 at 117167e849
- ips consumes?: +9.1% with A/A 0.48% (best base 1.45M / 1.45M, candidate 1.58M), JIT-flat in 15 windows
- ips emitting?: +4.6% with A/A 2.48% (best base 878.9k / 857.4k, candidate 907.9k), JIT-flat in 15 windows
