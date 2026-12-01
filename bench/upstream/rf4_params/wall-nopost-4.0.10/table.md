Time per call, Ruby 4.0.10, no JIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42` | 465.95 µs | 454.23 µs | −2.9% |
| `GET /items/42?page=2&per_page=20` | 514.97 µs | 502.22 µs | −2.4% |
| `GET /ok` | 439.54 µs | 428.52 µs | −2.8% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/wall-nopost-4.0.10.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails-nopost at 8ad04cef7d
- wall GET /items/42: −2.9% [−3.6%, −2.3%] with A/A +0.4% [−0.3%, +1.2%] (102 calls × 30 windows per process)
- wall GET /items/42?page=2&per_page=20: −2.4% [−2.9%, −1.7%] with A/A +0.3% [−0.6%, +1.0%] (88 calls × 30 windows per process)
- wall GET /ok: −2.8% [−3.3%, −1.8%] with A/A +0.5% [−0.7%, +1.0%] (108 calls × 30 windows per process)
