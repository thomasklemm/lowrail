Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `view t(:hello)` | 3.61 µs | 3.47 µs | within noise |
| `view t(:greeting, name:)` | 8.35 µs | 8.23 µs | within noise |
| `controller t(:hello)` | 2.99 µs | 2.87 µs | −4.9% |
| `view t(:greeting_html, name:)` | 10.63 µs | 10.95 µs | +2.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/th1/2026-12-21/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-th1 at 77c497bd48
- wall view t(:hello): −4.1% [−5.3%, +0.2%] with A/A +0.3% [−3.8%, +3.7%] (5180 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall view t(:greeting, name:): −1.4% [−4.0%, +1.3%] with A/A −1.9% [−3.8%, +1.6%] (2352 calls × 12 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall controller t(:hello): −4.9% [−7.0%, −2.1%] with A/A −2.2% [−5.9%, +2.8%] (6245 calls × 12 windows per process), JIT-flat in 30 processes
- wall view t(:greeting_html, name:): +2.4% [+0.7%, +5.5%] with A/A −0.1% [−3.2%, +4.6%] (1796 calls × 12 windows per process), JIT-flat in 30 processes
