Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `prepare_statement (short 76B)` | 0.63 µs | 0.30 µs | −52.8% |
| `prepare_statement (long 1KB)` | 1.56 µs | 0.65 µs | −58.3% |
| `Pgp1Item.find(id)` | 92.25 µs | 91.17 µs | −1.1% |
| `Pgp1Item.where(title:).limit(1).to_a` | 127.65 µs | 126.35 µs | −1.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/pgp1/2026-12-21/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-pgp1 at f1c90b73e3
- wall prepare_statement (short 76B): −52.8% [−53.1%, −52.7%] with A/A −0.2% [−0.6%, +1.5%] (32133 calls × 12 windows per process), JIT-flat in 30 processes
- wall prepare_statement (long 1KB): −58.3% [−58.7%, −58.1%] with A/A −0.2% [−1.0%, +2.1%] (10810 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.find(id): −1.1% [−2.0%, −0.0%] with A/A +0.8% [−0.8%, +1.6%] (210 calls × 12 windows per process), JIT-flat in 30 processes
- wall Pgp1Item.where(title:).limit(1).to_a: −1.6% [−1.8%, −0.4%] with A/A +1.8% [−0.0%, +3.1%] (158 calls × 12 windows per process), JIT-flat in 30 processes
