benchmark-ips, Ruby 4.0.10, YJIT, best of 5 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `formats = ["*/*"]` | 195.1k i/s | 305.9k i/s | +56.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-ips-gated.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- ips formats = ["*/*"]: +56.8% with A/A 0.30% (best base 195.4k / 194.8k, candidate 305.9k), JIT-flat in 15 windows
