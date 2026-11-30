Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, browser Accept` | 349 | 350 | 914,264 | 894,139 | −2.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-browser-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp-rf1 (not a git checkout; Gemfile points at /home/user/w/rails-rf1, b7c28a0972)
- zjit GET /items/42, browser Accept: instructions −2.2% with A/A 0.03% (base 914,127 / 914,402, candidate 894,139), JIT-flat in 6 windows
