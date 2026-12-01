Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42` | 212.50 µs | 210.05 µs | within noise |
| `GET /items/42?page=2&per_page=20` | 238.78 µs | 232.27 µs | −1.9% |
| `GET /ok` | 196.95 µs | 196.19 µs | −0.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/wall-pfmemo-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails-pfmemo at f52122049c
- wall GET /items/42: −0.7% [−1.1%, +0.1%] with A/A +0.6% [−1.0%, +1.4%] (221 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall GET /items/42?page=2&per_page=20: −1.9% [−3.0%, −1.6%] with A/A −0.0% [−1.1%, +1.2%] (199 calls × 30 windows per process), JIT-flat in 90 processes
- wall GET /ok: −0.6% [−1.2%, −0.0%] with A/A −0.3% [−1.2%, +0.8%] (246 calls × 30 windows per process), JIT-flat in 90 processes
