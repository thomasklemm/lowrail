Time per call, Ruby 4.1.0dev, ZJIT, 12 rounds of fresh processes on one core

| | generated | fatal | Change |
| --- | ---: | ---: | ---: |
| `GET /up` | 166.24 µs | 168.65 µs | +1.3% |
| `GET /ok` | 203.57 µs | 135.41 µs | −33.0% |
| `GET /items/42` | 230.97 µs | 155.63 µs | −32.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/request_floor/wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp at fatal: not (dirty)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/floorapp-fatal at fatal: not (dirty)
- wall GET /up: +1.3% [+0.1%, +3.3%] with A/A −1.8% [−3.9%, +1.5%] (307 calls × 30 windows per process), JIT-flat in 36 processes
- wall GET /ok: −33.0% [−33.5%, −31.9%] with A/A −0.5% [−4.1%, +0.0%] (252 calls × 30 windows per process), JIT-flat in 36 processes
- wall GET /items/42: −32.1% [−33.2%, −30.8%] with A/A −0.8% [−4.6%, +0.2%] (207 calls × 30 windows per process), JIT-flat in 36 processes
