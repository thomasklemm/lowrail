Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 256 | 256 | 697,534 | 694,721 | −0.4% |
| `GET /items/42` | 267 | 267 | 742,667 | 739,809 | −0.4% |
| `ActionController::LogSubscriber#consumes?` | 0 | 0 | 7,774 | 7,166 | −7.8% |
| `EventReporter#emitting?` | 1 | 1 | 13,006 | 12,364 | −4.9% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pm3/body/PM3-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp-pm3 (not a git checkout; Gemfile points at /home/user/w/rails-pm3, lib identical to 117167e849)
- zjit GET /ok: instructions −0.4% with A/A 0.04% (base 697,678 / 697,390, candidate 694,721), JIT-flat in 6 windows
- zjit GET /items/42: instructions −0.4% with A/A 0.34% (base 741,405 / 743,928, candidate 739,809), JIT-flat in 6 windows
- zjit ActionController::LogSubscriber#consumes?: instructions −7.8% with A/A 0.03% (base 7,775 / 7,773, candidate 7,166), JIT-flat in 6 windows
- zjit EventReporter#emitting?: instructions −4.9% with A/A 0.15% (base 12,996 / 13,016, candidate 12,364), JIT-flat in 6 windows
