Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, browser Accept` | 353 | 354 | 1,473,045 | 1,450,146 | −1.6% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, browser Accept` | 357 | 358 | 891,563 | 871,673 | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-browser.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp-rf1 (not a git checkout; Gemfile points at /home/user/w/rails-rf1, b7c28a0972)
- interp GET /items/42, browser Accept: instructions −1.6% with A/A 0.05% (base 1,473,396 / 1,472,694, candidate 1,450,146)
- yjit GET /items/42, browser Accept: instructions −2.2% with A/A 0.01% (base 891,512 / 891,613, candidate 871,673): not JIT-flat (base n200 compiled_block_count +1), no claim
