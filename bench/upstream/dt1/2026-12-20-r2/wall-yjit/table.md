Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `find, then changed? (30 cols)` | 78.99 µs | 54.64 µs | not JIT-flat, no claim |
| `find, then update! of one column (30 cols)` | 410.69 µs | 409.88 µs | not JIT-flat, no claim |
| `materialized, then update! (CASA)` | 421.90 µs | 414.86 µs | not JIT-flat, no claim |
| `all-built unmaterialized, then update! (CASA)` | 411.67 µs | 415.85 µs | not JIT-flat, no claim |
| `all-read, then update! (CASA)` | 457.70 µs | 458.29 µs | not JIT-flat, no claim |
| `reused record, two update! calls` | 717.96 µs | 706.02 µs | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/dt1/2026-12-20-r2/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 544db9a9ab
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-dt1 at 58552d01a8
- wall find, then changed? (30 cols): −30.7% [−31.6%, −27.8%] with A/A +1.2% [−1.8%, +3.6%] (612 calls × 30 windows per process): not JIT-flat (r4 base2 compiled_block_count +3, r5 candidate compiled_block_count +4, r7 candidate compiled_block_count +2, …), no claim
- wall find, then update! of one column (30 cols): −1.4% [−3.0%, +0.4%] with A/A +0.4% [−1.7%, +1.9%] (118 calls × 30 windows per process): not JIT-flat (r1 candidate compiled_block_count +8, r2 base compiled_block_count +7, r3 candidate compiled_block_count +6, …), no claim
- wall materialized, then update! (CASA): −0.6% [−2.9%, +1.7%] with A/A +0.5% [−1.9%, +2.6%] (120 calls × 30 windows per process): not JIT-flat (r1 base compiled_block_count +1, r1 candidate compiled_block_count +1, r2 base compiled_block_count +9, …), no claim
- wall all-built unmaterialized, then update! (CASA): +2.1% [−0.9%, +3.0%] with A/A −0.0% [−2.3%, +2.1%] (121 calls × 30 windows per process): not JIT-flat (r1 base compiled_block_count +4, r3 base compiled_block_count +5, r3 base2 compiled_block_count +3, …), no claim
- wall all-read, then update! (CASA): −0.9% [−1.9%, +2.0%] with A/A −1.7% [−3.3%, +2.4%] (106 calls × 30 windows per process): not JIT-flat (r3 base compiled_iseq_count +1, r3 base compiled_block_count +8, r4 candidate compiled_iseq_count +1, …), no claim
- wall reused record, two update! calls: −1.5% [−3.4%, +0.3%] with A/A +1.0% [−2.3%, +2.2%] (68 calls × 30 windows per process): not JIT-flat (r2 base2 compiled_block_count +4, r5 base2 compiled_block_count +22, r6 base2 compiled_block_count +1, …), no claim
