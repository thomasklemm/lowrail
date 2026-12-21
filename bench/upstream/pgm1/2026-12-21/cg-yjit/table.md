Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `exec_prepared (1 param)` | 1 | 1 | 9,732 | 9,276 | −4.7% |
| `send_query_prepared (1 param)` | 1 | 1 | 9,924 | 9,473 | −4.6% |
| `exec_params (1 param)` | 1 | 1 | 10,392 | 9,877 | −5.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgm1/2026-12-21/cg-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg at af3422f653
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg-wt-memset at 558ab30640
- yjit exec_prepared (1 param): instructions −4.7% with A/A 1.22% (base 9,792 / 9,672, candidate 9,276), JIT-flat in 6 windows
- yjit send_query_prepared (1 param): instructions −4.6% with A/A 1.29% (base 9,860 / 9,988, candidate 9,473), JIT-flat in 6 windows
- yjit exec_params (1 param): instructions −5.0% with A/A 0.00% (base 10,392 / 10,393, candidate 9,877), JIT-flat in 6 windows
