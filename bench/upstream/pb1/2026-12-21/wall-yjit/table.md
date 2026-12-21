Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `expand_from_hash (1 key)` | 2.12 µs | 1.96 µs | −8.4% |
| `expand_from_hash (2 keys)` | 4.08 µs | 3.87 µs | −5.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pb1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pb1 at 345cb510db
- wall expand_from_hash (1 key): −8.4% [−9.8%, −5.6%] with A/A +1.7% [−3.3%, +5.6%] (9226 calls × 12 windows per process), JIT-flat in 30 processes
- wall expand_from_hash (2 keys): −5.5% [−7.9%, −2.7%] with A/A +2.8% [−2.5%, +7.6%] (4629 calls × 12 windows per process), JIT-flat in 30 processes
