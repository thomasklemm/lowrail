Time per call, Ruby 4.0.10, no JIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `GET /items/42` | 465.37 µs | 464.11 µs | −1.0% |
| `GET /items/42?page=2&per_page=20` | 514.45 µs | 508.32 µs | −1.8% |
| `GET /ok` | 442.79 µs | 440.70 µs | −1.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/wall-pfmemo-4.0.10.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails-pfmemo at f52122049c
- wall GET /items/42: −1.0% [−1.6%, −0.2%] with A/A +0.4% [−1.1%, +1.0%] (106 calls × 30 windows per process)
- wall GET /items/42?page=2&per_page=20: −1.8% [−2.3%, −1.0%] with A/A +0.6% [−0.7%, +1.5%] (96 calls × 30 windows per process)
- wall GET /ok: −1.2% [−1.8%, −0.2%] with A/A +0.2% [−1.3%, +1.3%] (102 calls × 30 windows per process)
