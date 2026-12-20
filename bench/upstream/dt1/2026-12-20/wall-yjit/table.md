Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `find, then changed? (30 cols)` | 83.87 µs | 58.85 µs | −29.8% |
| `find, then update! of one column (30 cols)` | 435.76 µs | 396.32 µs | −9.1% |
| `materialized, then update! (CASA)` | 444.55 µs | 431.31 µs | −2.2% |
| `all-built unmaterialized, then update! (CASA)` | 435.07 µs | 426.47 µs | −2.1% |
| `all-read, then update! (CASA)` | 483.93 µs | 474.69 µs | −2.1% |
| `reused record, two update! calls` | 754.34 µs | 692.90 µs | −7.9% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/dt1/2026-12-20/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 544db9a9ab
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-dt1 at 58c2052887
- wall find, then changed? (30 cols): −29.8% [−30.1%, −29.0%] with A/A −0.3% [−1.4%, +0.3%] (241 calls × 12 windows per process), JIT-flat in 30 processes
- wall find, then update! of one column (30 cols): −9.1% [−10.3%, −7.9%] with A/A −0.6% [−1.9%, +1.1%] (48 calls × 12 windows per process), JIT-flat in 30 processes
- wall materialized, then update! (CASA): −2.2% [−3.4%, −1.6%] with A/A −0.5% [−2.1%, +0.9%] (47 calls × 12 windows per process), JIT-flat in 30 processes
- wall all-built unmaterialized, then update! (CASA): −2.1% [−3.3%, −1.0%] with A/A −1.1% [−3.0%, +0.7%] (48 calls × 12 windows per process), JIT-flat in 30 processes
- wall all-read, then update! (CASA): −2.1% [−3.4%, −1.3%] with A/A −1.1% [−3.5%, +0.5%] (42 calls × 12 windows per process), JIT-flat in 30 processes
- wall reused record, two update! calls: −7.9% [−9.3%, −6.6%] with A/A −1.4% [−3.2%, +1.2%] (27 calls × 12 windows per process), JIT-flat in 30 processes
