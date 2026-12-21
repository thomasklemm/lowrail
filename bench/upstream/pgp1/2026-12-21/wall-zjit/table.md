Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `prepare_statement (short 76B)` | 0.62 µs | 0.29 µs | −53.7% |
| `prepare_statement (long 1KB)` | 1.55 µs | 0.64 µs | −58.5% |
| `Pgp1Item.find(id)` | 92.15 µs | 91.83 µs | within noise |
| `Pgp1Item.where(title:).limit(1).to_a` | 128.05 µs | 126.95 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgp1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgp1 at 659b6bd282
- wall prepare_statement (short 76B): −53.7% [−53.9%, −53.7%] with A/A −0.0% [−1.0%, +0.5%] (31146 calls × 12 windows per process), JIT-flat in 30 processes
- wall prepare_statement (long 1KB): −58.5% [−58.8%, −58.5%] with A/A +0.1% [−0.6%, +0.4%] (12722 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.find(id): −0.2% [−1.3%, +2.2%] with A/A −0.4% [−1.2%, +0.6%] (212 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall Pgp1Item.where(title:).limit(1).to_a: −0.7% [−1.9%, +1.5%] with A/A +0.1% [−1.2%, +1.5%] (160 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
