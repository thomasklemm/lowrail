Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 256 | 256 | 697,954 | 674,681 | −3.3% |
| `GET /items/42` | 267 | 267 | 743,863 | 720,548 | −3.1% |
| `GET /items/42, Accept: application/json` | 267 | 267 | 713,860 | 713,294 | −0.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-floor-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp-rf1 (not a git checkout; Gemfile points at /home/user/w/rails-rf1, b7c28a0972)
- zjit GET /ok: instructions −3.3% with A/A 0.11% (base 698,341 / 697,566, candidate 674,681), JIT-flat in 6 windows
- zjit GET /items/42: instructions −3.1% with A/A 0.12% (base 743,401 / 744,325, candidate 720,548), JIT-flat in 6 windows
- zjit GET /items/42, Accept: application/json: instructions −0.1% with A/A 0.05% (base 713,683 / 714,038, candidate 713,294), JIT-flat in 6 windows
