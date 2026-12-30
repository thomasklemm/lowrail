Time per call, Ruby 4.1.0, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `before_commit_records (1 record)` | 2.04 µs | 1.47 µs | −27.7% |
| `single-record update!` | 96.77 µs | 94.84 µs | −2.1% |
| `3-record transaction update!` | 226.40 µs | 221.77 µs | −2.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /tmp/tx1-wall2.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux], /tmp/now at a08502b3e0
- candidate: ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux], /tmp/tx1b at e67efbb30b
- wall before_commit_records (1 record): −27.7% [−28.6%, −26.9%] with A/A +0.1% [−1.0%, +1.7%] (22745 calls × 12 windows per process), JIT-flat in 30 processes
- wall single-record update!: −2.1% [−2.8%, −0.0%] with A/A +1.1% [−0.5%, +2.5%] (512 calls × 12 windows per process), JIT-flat in 30 processes
- wall 3-record transaction update!: −2.1% [−2.3%, −0.9%] with A/A +0.1% [−1.1%, +1.0%] (220 calls × 12 windows per process), JIT-flat in 30 processes
