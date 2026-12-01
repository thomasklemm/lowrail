Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42, Accept: */*` | 334.32 µs | 328.74 µs | −1.9% |
| `GET /items/42, Accept: application/json` | 328.12 µs | 326.60 µs | within noise |
| `LookupContext#formats = ["*/*"]` | 3.23 µs | 1.47 µs | −54.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- wall GET /items/42, Accept: */*: −1.9% [−2.8%, −1.2%] with A/A −0.5% [−1.4%, +0.4%] (148 calls × 30 windows per process), JIT-flat in 90 processes
- wall GET /items/42, Accept: application/json: −0.9% [−1.4%, +0.2%] with A/A −0.4% [−1.6%, +0.4%] (149 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall LookupContext#formats = ["*/*"]: −54.3% [−54.6%, −53.8%] with A/A −0.5% [−1.1%, +0.5%] (14936 calls × 30 windows per process), JIT-flat in 90 processes
