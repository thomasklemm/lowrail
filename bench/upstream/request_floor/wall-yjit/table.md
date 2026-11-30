Time per call, Ruby 4.0.10, YJIT, 12 rounds of fresh processes on one core

| | generated | fatal | Change |
| --- | ---: | ---: | ---: |
| `GET /up` | 170.23 µs | 171.46 µs | not JIT-flat, no claim |
| `GET /ok` | 201.65 µs | 133.62 µs | not JIT-flat, no claim |
| `GET /items/42` | 214.53 µs | 140.36 µs | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/request_floor/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp at fatal: not (dirty)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp-fatal at fatal: not (dirty)
- wall GET /up: −0.3% [−1.7%, +1.7%] with A/A +0.1% [−1.5%, +2.3%] (291 calls × 30 windows per process): not JIT-flat (r4 base compiled_block_count +1, r5 candidate compiled_block_count +1, r7 candidate compiled_block_count +1, …), no claim
- wall GET /ok: −33.8% [−34.6%, −32.5%] with A/A −0.8% [−2.2%, +0.9%] (249 calls × 30 windows per process): not JIT-flat (r1 candidate compiled_block_count +1, r1 base2 compiled_block_count +1, r5 base compiled_block_count +1, …), no claim
- wall GET /items/42: −35.0% [−36.1%, −33.9%] with A/A +0.3% [−1.7%, +0.9%] (233 calls × 30 windows per process): not JIT-flat (r2 base compiled_block_count +1, r4 base2 compiled_block_count +1, r5 base2 compiled_block_count +1, …), no claim
