Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `before_commit_records (1 record)` | 1.73 µs | 0.12 µs | −92.8% |
| `single-record update!` | 176.03 µs | 166.88 µs | −5.1% |
| `3-record transaction update!` | 379.23 µs | 372.19 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/tx1/2026-12-20/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-tx1 at cd3e31ce92
- wall before_commit_records (1 record): −92.8% [−92.9%, −92.7%] with A/A −1.1% [−2.4%, +1.3%] (11029 calls × 12 windows per process), JIT-flat in 30 processes
- wall single-record update!: −5.1% [−5.5%, −4.2%] with A/A −0.4% [−1.5%, +0.5%] (116 calls × 12 windows per process), JIT-flat in 30 processes
- wall 3-record transaction update!: −1.8% [−2.7%, −1.4%] with A/A −0.9% [−1.5%, −0.2%] (53 calls × 12 windows per process), JIT-flat in 30 processes: A/A interval excludes 0, no claim
