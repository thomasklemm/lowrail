Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `prepare_statement (short 76B)` | 0.48 µs | 0.17 µs | −64.9% |
| `prepare_statement (long 1KB)` | 1.29 µs | 0.47 µs | −63.5% |
| `Pgp1Item.find(id)` | 94.67 µs | 93.05 µs | −1.9% |
| `Pgp1Item.where(title:).limit(1).to_a` | 129.26 µs | 127.96 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgp1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgp1 at f1c90b73e3
- wall prepare_statement (short 76B): −64.9% [−65.0%, −64.7%] with A/A +0.6% [−0.9%, +1.0%] (39479 calls × 12 windows per process), JIT-flat in 30 processes
- wall prepare_statement (long 1KB): −63.5% [−63.5%, −63.3%] with A/A +0.6% [−0.2%, +1.3%] (14262 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.find(id): −1.9% [−2.3%, −0.9%] with A/A +0.4% [−0.7%, +2.0%] (209 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.where(title:).limit(1).to_a: −0.5% [−1.8%, +1.2%] with A/A +0.9% [−1.2%, +2.3%] (145 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
