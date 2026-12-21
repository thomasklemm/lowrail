Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `pipeline 50x send_query_prepared` | 160.38 µs | 159.41 µs | within noise |
| `pipeline 50x send_query_params` | 186.63 µs | 186.81 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgm1/2026-12-21/wall-yjit-pipeline.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg at af3422f653
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/ruby-pg-wt-memset at 558ab30640
- wall pipeline 50x send_query_prepared: −0.1% [−1.8%, +1.0%] with A/A −0.4% [−0.9%, +1.1%] (150 calls × 15 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall pipeline 50x send_query_params: −0.5% [−2.1%, +1.4%] with A/A +0.4% [−2.2%, +2.9%] (133 calls × 15 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
