Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `prepare_statement (short 76B)` | 0.49 µs | 0.16 µs | −66.7% |
| `prepare_statement (long 1KB)` | 1.31 µs | 0.46 µs | −64.2% |
| `Pgp1Item.find(id)` | 95.13 µs | 94.28 µs | within noise |
| `Pgp1Item.where(title:).limit(1).to_a` | 129.81 µs | 129.25 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgp1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgp1 at 659b6bd282
- wall prepare_statement (short 76B): −66.7% [−67.2%, −66.5%] with A/A −1.0% [−3.1%, +0.0%] (42305 calls × 12 windows per process), JIT-flat in 30 processes
- wall prepare_statement (long 1KB): −64.2% [−64.5%, −64.0%] with A/A +0.0% [−1.0%, +0.8%] (14494 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.find(id): −0.5% [−2.0%, +0.8%] with A/A −1.0% [−3.1%, +1.8%] (210 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall Pgp1Item.where(title:).limit(1).to_a: +0.6% [−0.2%, +2.0%] with A/A −1.9% [−2.5%, −0.4%] (151 calls × 12 windows per process), JIT-flat in 30 processes: A/A interval excludes 0, no claim
