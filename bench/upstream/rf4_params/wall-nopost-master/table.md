Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42` | 215.21 µs | 208.55 µs | not JIT-flat, no claim |
| `GET /items/42?page=2&per_page=20` | 241.44 µs | 233.90 µs | not JIT-flat, no claim |
| `GET /ok` | 199.12 µs | 191.61 µs | −2.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/wall-nopost-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails-nopost at 8ad04cef7d
- wall GET /items/42: −1.7% [−2.7%, −0.7%] with A/A −0.6% [−1.6%, +1.0%] (193 calls × 30 windows per process): not JIT-flat (r21 base2 compiled_iseq_count +1, r21 base2 compiled_side_exit_count +10), no claim
- wall GET /items/42?page=2&per_page=20: −2.3% [−2.8%, −1.1%] with A/A +0.1% [−1.8%, +0.7%] (201 calls × 30 windows per process): not JIT-flat (r16 candidate compiled_iseq_count +3, r16 candidate compiled_side_exit_count +40), no claim
- wall GET /ok: −2.4% [−3.4%, −1.3%] with A/A −0.6% [−1.5%, +0.6%] (248 calls × 30 windows per process), JIT-flat in 90 processes
