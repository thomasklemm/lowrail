benchmark-ips, Ruby 4.0.10, YJIT, best of 5 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42, Accept: */*` | 2.8k i/s | 2.8k i/s | −1.5% |
| `GET /items/42, Accept: application/json` | 2.9k i/s | 2.9k i/s | −0.9% |
| `LookupContext#formats = ["*/*"]` | 206.0k i/s | 320.7k i/s | +55.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-ips.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- ips GET /items/42, Accept: */*: −1.5% with A/A 0.74% (best base 2.9k / 2.8k, candidate 2.8k), JIT-flat in 15 windows
- ips GET /items/42, Accept: application/json: −0.9% with A/A 0.73% (best base 2.9k / 2.9k, candidate 2.9k), JIT-flat in 15 windows
- ips LookupContext#formats = ["*/*"]: +55.7% with A/A 0.26% (best base 205.7k / 206.3k, candidate 320.7k), JIT-flat in 15 windows
