Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `prepare_statement (long 1KB)` | 1 | 0 | 10,710 | 4,009 | −62.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgp1/2026-12-21/cg-yjit-long.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgp1 at 659b6bd282
- yjit prepare_statement (long 1KB): instructions −62.6% with A/A 0.54% (base 10,681 / 10,739, candidate 4,009), JIT-flat in 6 windows
