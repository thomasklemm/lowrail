Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `GET /ok` | 193.47 µs | 193.44 µs | within noise |
| `GET /items/42` | 212.03 µs | 212.04 µs | not JIT-flat, no claim |
| `ActionController::LogSubscriber#consumes?` | 0.83 µs | 0.77 µs | not JIT-flat, no claim |
| `EventReporter#emitting?` | 1.57 µs | 1.52 µs | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pm3/body/PM3-wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp at fatal: not (dirty)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp-pm3 at fatal: not (dirty)
- wall GET /ok: +0.2% [−1.1%, +1.8%] with A/A +0.5% [−0.9%, +2.4%] (252 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall GET /items/42: +0.1% [−0.9%, +1.1%] with A/A +0.2% [−0.7%, +2.4%] (231 calls × 30 windows per process): not JIT-flat (r23 base compiled_iseq_count +3, r23 base compiled_side_exit_count +40), no claim
- wall ActionController::LogSubscriber#consumes?: −7.8% [−8.0%, −7.5%] with A/A +0.1% [−0.2%, +0.3%] (57890 calls × 30 windows per process): not JIT-flat (r4 base2 compiled_iseq_count +1, r4 base2 compiled_side_exit_count +12, r14 base compiled_iseq_count +1, …), no claim
- wall EventReporter#emitting?: −3.2% [−3.4%, −3.0%] with A/A +0.2% [−0.2%, +0.6%] (32113 calls × 30 windows per process): not JIT-flat (r4 base compiled_iseq_count +1, r4 base compiled_side_exit_count +12, r6 base2 compiled_iseq_count +1, …), no claim
