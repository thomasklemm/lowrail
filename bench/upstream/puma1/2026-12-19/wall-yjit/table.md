Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `str_headers_rack3_8_keepalive` | 8.72 µs | 5.46 µs | −37.4% |
| `str_headers_rack3_8_close` | 9.26 µs | 5.81 µs | −37.4% |
| `str_headers_rack2_8_uppercase` | 8.67 µs | 7.58 µs | −12.2% |
| `str_headers_custom_8_lowercase` | 7.99 µs | 7.02 µs | −11.8% |
| `request_has_close_keepalive` | 0.21 µs | 0.08 µs | −61.7% |
| `request_has_close_close` | 0.52 µs | 0.12 µs | −76.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/puma1/2026-12-19/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/puma at d4b4645ff1
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/puma-wt-puma1 at d4b4645ff1 (dirty)
- wall str_headers_rack3_8_keepalive: −37.4% [−37.7%, −36.7%] with A/A −0.1% [−0.5%, +0.2%] (2267 calls × 20 windows per process), JIT-flat in 30 processes
- wall str_headers_rack3_8_close: −37.4% [−37.7%, −36.0%] with A/A −0.2% [−0.9%, +0.3%] (2096 calls × 20 windows per process), JIT-flat in 30 processes
- wall str_headers_rack2_8_uppercase: −12.2% [−13.4%, −9.7%] with A/A −0.4% [−0.8%, +0.3%] (2241 calls × 20 windows per process), JIT-flat in 30 processes
- wall str_headers_custom_8_lowercase: −11.8% [−12.9%, −8.9%] with A/A −0.0% [−0.7%, +0.3%] (2371 calls × 20 windows per process), JIT-flat in 30 processes
- wall request_has_close_keepalive: −61.7% [−61.9%, −61.4%] with A/A −0.2% [−0.5%, +0.2%] (90242 calls × 20 windows per process), JIT-flat in 30 processes
- wall request_has_close_close: −76.4% [−76.6%, −76.2%] with A/A +0.1% [−1.5%, +0.9%] (38317 calls × 20 windows per process), JIT-flat in 30 processes
