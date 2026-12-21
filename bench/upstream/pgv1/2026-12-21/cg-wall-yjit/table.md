Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `PG::Result#values (1x5)` | 6 | 6 | 3,193 | 3,053 | −4.4% |
| `PG::Result#values (20x10)` | 201 | 201 | 86,880 | 74,766 | −13.9% |
| `PG::Result#values (100x15)` | 1,501 | 1,501 | 644,818 | 550,812 | −14.6% |

Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `PG::Result#values (1x5)` | 0.40 µs | 0.38 µs | −6.2% |
| `PG::Result#values (20x10)` | 13.13 µs | 11.70 µs | −10.6% |
| `PG::Result#values (100x15)` | 90.47 µs | 79.54 µs | −11.9% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgv1/2026-12-21/cg-wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg at af3422f653
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg-wt-values at 5125b8e814
- yjit PG::Result#values (1x5): instructions −4.4% with A/A 0.00% (base 3,193 / 3,193, candidate 3,053), JIT-flat in 6 windows
- yjit PG::Result#values (20x10): instructions −13.9% with A/A 0.18% (base 86,956 / 86,804, candidate 74,766), JIT-flat in 6 windows
- yjit PG::Result#values (100x15): instructions −14.6% with A/A 0.14% (base 644,377 / 645,259, candidate 550,812), JIT-flat in 6 windows
- wall PG::Result#values (1x5): −6.2% [−6.8%, −5.6%] with A/A −1.4% [−4.0%, +0.4%] (50513 calls × 15 windows per process), JIT-flat in 30 processes
- wall PG::Result#values (20x10): −10.6% [−11.7%, −10.2%] with A/A −1.3% [−1.8%, +0.7%] (1387 calls × 15 windows per process), JIT-flat in 30 processes
- wall PG::Result#values (100x15): −11.9% [−12.4%, −11.3%] with A/A −0.3% [−1.6%, +0.4%] (249 calls × 15 windows per process), JIT-flat in 30 processes
