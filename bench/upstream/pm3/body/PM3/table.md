Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 258 | 258 | 1,176,425 | 1,163,451 | −1.1% |
| `GET /items/42` | 270 | 270 | 1,247,048 | 1,234,851 | −1.0% |
| `ActionController::LogSubscriber#consumes?` | 0 | 0 | 15,111 | 12,932 | −14.4% |
| `EventReporter#emitting?` | 1 | 1 | 22,588 | 20,420 | −9.6% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 262 | 262 | 689,537 | 685,450 | −0.6% |
| `GET /items/42` | 274 | 274 | 718,423 | 714,887 | −0.5% |
| `ActionController::LogSubscriber#consumes?` | 0 | 0 | 7,797 | 7,239 | −7.2% |
| `EventReporter#emitting?` | 1 | 1 | 12,700 | 12,136 | −4.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pm3/body/PM3.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp-pm3 (not a git checkout; Gemfile points at /home/user/w/rails-pm3, lib identical to 117167e849)
- interp GET /ok: instructions −1.1% with A/A 0.03% (base 1,176,622 / 1,176,229, candidate 1,163,451)
- interp GET /items/42: instructions −1.0% with A/A 0.00% (base 1,247,076 / 1,247,020, candidate 1,234,851)
- interp ActionController::LogSubscriber#consumes?: instructions −14.4% with A/A 0.03% (base 15,109 / 15,113, candidate 12,932)
- interp EventReporter#emitting?: instructions −9.6% with A/A 0.11% (base 22,577 / 22,600, candidate 20,420)
- yjit GET /ok: instructions −0.6% with A/A 0.06% (base 689,319 / 689,755, candidate 685,450), JIT-flat in 6 windows
- yjit GET /items/42: instructions −0.5% with A/A 0.07% (base 718,687 / 718,160, candidate 714,887), JIT-flat in 6 windows
- yjit ActionController::LogSubscriber#consumes?: instructions −7.2% with A/A 0.03% (base 7,798 / 7,796, candidate 7,239), JIT-flat in 6 windows
- yjit EventReporter#emitting?: instructions −4.4% with A/A 0.14% (base 12,709 / 12,691, candidate 12,136), JIT-flat in 6 windows
