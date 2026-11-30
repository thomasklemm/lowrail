Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, Accept: */*` | 385 | 385 | 1,025,221 | 999,718 | −2.5% |
| `GET /items/42, Accept: application/json` | 385 | 385 | 995,059 | 994,057 | within noise |
| `LookupContext#formats = ["*/*"]` | 4 | 4 | 36,369 | 13,314 | −63.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- zjit GET /items/42, Accept: */*: instructions −2.5% with A/A 0.11% (base 1,025,784 / 1,024,658, candidate 999,718), JIT-flat in 6 windows
- zjit GET /items/42, Accept: application/json: instructions −0.1% with A/A 0.10% (base 994,553 / 995,564, candidate 994,057), JIT-flat in 6 windows: inside the A/A, no claim
- zjit LookupContext#formats = ["*/*"]: instructions −63.4% with A/A 0.36% (base 36,304 / 36,434, candidate 13,314), JIT-flat in 6 windows
