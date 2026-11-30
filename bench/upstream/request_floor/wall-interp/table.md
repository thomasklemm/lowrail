Time per call, Ruby 4.0.10, no JIT, 12 rounds of fresh processes on one core

| | generated | fatal | Change |
| --- | ---: | ---: | ---: |
| `GET /up` | 408.01 µs | 406.36 µs | within noise |
| `GET /ok` | 443.45 µs | 311.65 µs | −29.6% |
| `GET /items/42` | 470.09 µs | 329.24 µs | −29.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/request_floor/wall-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp at fatal: not (dirty)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp-fatal at fatal: not (dirty)
- wall GET /up: +0.2% [−2.4%, +1.4%] with A/A −1.8% [−2.8%, +1.7%] (116 calls × 30 windows per process): interval includes 0, no claim
- wall GET /ok: −29.6% [−30.4%, −27.8%] with A/A −1.0% [−3.4%, +1.1%] (105 calls × 30 windows per process)
- wall GET /items/42: −29.7% [−31.4%, −27.9%] with A/A −1.6% [−2.7%, +1.1%] (100 calls × 30 windows per process)
