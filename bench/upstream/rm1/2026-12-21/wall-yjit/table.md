Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `where.merge(where)` | 4.80 µs | 3.72 µs | −21.9% |
| `where.merge(all)` | 3.60 µs | 1.99 µs | −44.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/rm1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-rm1 at 271559961b
- wall where.merge(where): −21.9% [−23.3%, −19.8%] with A/A −2.5% [−5.2%, +0.4%] (3959 calls × 12 windows per process), JIT-flat in 30 processes
- wall where.merge(all): −44.7% [−47.2%, −43.0%] with A/A −1.3% [−4.2%, +0.8%] (4968 calls × 12 windows per process), JIT-flat in 30 processes
