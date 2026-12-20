Time per call, Ruby 4.1.0dev, ZJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `joins(:wc1_author).to_sql` | 31.85 µs | 30.89 µs | within noise |
| `joins(:wc1_author, :wc1_comments).to_sql` | 52.62 µs | 50.12 µs | within noise |
| `left_joins(:wc1_author, :wc1_comments).to_sql` | 57.43 µs | 54.22 µs | within noise |
| `eager_load(:wc1_author, :wc1_comments).to_a` | 308.72 µs | 301.71 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/wc1/2026-12-20/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.1.0dev (2026-12-20T20:43:59Z master 7bc5bc38c7) +PRISM [x86_64-linux], /home/antigravity/rails-wt-wc1 at 5fc380a3dc
- wall joins(:wc1_author).to_sql: −2.1% [−4.9%, +2.7%] with A/A +3.1% [−0.3%, +4.4%] (606 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall joins(:wc1_author, :wc1_comments).to_sql: −3.1% [−7.5%, +0.4%] with A/A +2.0% [−0.9%, +5.2%] (370 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall left_joins(:wc1_author, :wc1_comments).to_sql: −4.8% [−6.3%, +0.9%] with A/A +0.7% [−1.4%, +5.2%] (315 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall eager_load(:wc1_author, :wc1_comments).to_a: −2.0% [−5.1%, +1.6%] with A/A +2.3% [−1.1%, +3.6%] (63 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
