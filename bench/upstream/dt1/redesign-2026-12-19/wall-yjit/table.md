Time per call, Ruby 4.0.10, YJIT, 4 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `find, then changed? (30 cols)` | 82.15 µs | 57.07 µs | within noise |
| `find, then update! of one column (30 cols)` | 419.63 µs | 376.98 µs | within noise |
| `materialized, then update! (CASA)` | 425.03 µs | 416.66 µs | within noise |
| `all-built unmaterialized, then update! (CASA)` | 416.30 µs | 405.83 µs | within noise |
| `all-read, then update! (CASA)` | 468.55 µs | 450.71 µs | within noise |
| `reused record, two update! calls` | 724.22 µs | 664.53 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/dt1/redesign-2026-12-19/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at e2123ef5d6
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-dt1 at 7770484af2
- wall find, then changed? (30 cols): −30.7% [−31.1%, −29.5%] with A/A +0.1% [−1.5%, +25.0%] (280 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall find, then update! of one column (30 cols): −10.7% [−11.0%, −9.3%] with A/A −0.7% [−1.4%, +22.1%] (51 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall materialized, then update! (CASA): −2.1% [−3.5%, −1.4%] with A/A −0.5% [−2.2%, +21.3%] (54 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall all-built unmaterialized, then update! (CASA): −2.7% [−3.6%, −1.9%] with A/A −0.4% [−2.1%, +22.0%] (59 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall all-read, then update! (CASA): −3.8% [−4.0%, −3.6%] with A/A −0.1% [−1.5%, +21.3%] (53 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall reused record, two update! calls: −8.6% [−9.5%, −7.9%] with A/A +0.2% [−2.0%, +20.9%] (32 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
