Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `before_commit_records (1 record)` | 1.72 µs | 0.12 µs | within noise |
| `single-record update!` | 157.99 µs | 154.39 µs | within noise |
| `3-record transaction update!` | 345.69 µs | 347.72 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/tx1/2026-12-20/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-tx1 at cd3e31ce92
- wall before_commit_records (1 record): −93.0% [−93.1%, −92.5%] with A/A −2.0% [−6.4%, −0.3%] (9739 calls × 12 windows per process), JIT-flat in 30 processes: A/A interval excludes 0, no claim
- wall single-record update!: −1.4% [−6.0%, +0.5%] with A/A −1.3% [−3.6%, +1.5%] (131 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall 3-record transaction update!: +0.2% [−2.4%, +2.6%] with A/A −1.3% [−5.4%, +2.1%] (58 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
