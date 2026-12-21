Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `joins(:wc1_author).to_sql` | 37.24 µs | 36.24 µs | −2.5% |
| `joins(:wc1_author, :wc1_comments).to_sql` | 56.39 µs | 54.41 µs | −3.7% |
| `left_joins(:wc1_author, :wc1_comments).to_sql` | 62.61 µs | 60.34 µs | −3.7% |
| `eager_load(:wc1_author, :wc1_comments).to_a` | 292.82 µs | 288.95 µs | −1.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/wc1/2026-12-20/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-wc1 at 5fc380a3dc
- wall joins(:wc1_author).to_sql: −2.5% [−3.9%, −1.8%] with A/A +0.3% [−2.0%, +1.3%] (545 calls × 12 windows per process), JIT-flat in 30 processes
- wall joins(:wc1_author, :wc1_comments).to_sql: −3.7% [−5.2%, −2.8%] with A/A −0.3% [−1.7%, +1.8%] (360 calls × 12 windows per process), JIT-flat in 30 processes
- wall left_joins(:wc1_author, :wc1_comments).to_sql: −3.7% [−4.9%, −2.7%] with A/A −0.5% [−2.5%, +1.1%] (328 calls × 12 windows per process), JIT-flat in 30 processes
- wall eager_load(:wc1_author, :wc1_comments).to_a: −1.6% [−2.3%, −0.6%] with A/A +0.5% [−2.6%, +1.0%] (70 calls × 12 windows per process), JIT-flat in 30 processes
