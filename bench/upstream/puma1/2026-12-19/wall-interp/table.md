Time per call, Ruby 4.0.10, no JIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `str_headers_rack3_8_keepalive` | 13.39 µs | 8.16 µs | −38.8% |
| `str_headers_rack3_8_close` | 13.86 µs | 8.23 µs | −40.6% |
| `str_headers_rack2_8_uppercase` | 13.31 µs | 11.83 µs | −10.7% |
| `str_headers_custom_8_lowercase` | 12.22 µs | 11.01 µs | within noise |
| `request_has_close_keepalive` | 0.38 µs | 0.25 µs | −34.8% |
| `request_has_close_close` | 0.82 µs | 0.26 µs | −67.7% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/puma1/2026-12-19/wall-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/puma at d4b4645ff1
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/puma-wt-puma1 at d4b4645ff1 (dirty)
- wall str_headers_rack3_8_keepalive: −38.8% [−39.8%, −37.8%] with A/A −0.5% [−1.4%, +0.8%] (1505 calls × 20 windows per process)
- wall str_headers_rack3_8_close: −40.6% [−41.3%, −39.9%] with A/A +0.0% [−1.2%, +0.5%] (1453 calls × 20 windows per process)
- wall str_headers_rack2_8_uppercase: −10.7% [−12.0%, −9.2%] with A/A −0.3% [−1.5%, +0.2%] (1521 calls × 20 windows per process)
- wall str_headers_custom_8_lowercase: −10.0% [−11.3%, −8.6%] with A/A −1.3% [−2.4%, −0.2%] (1660 calls × 20 windows per process): A/A interval excludes 0, no claim
- wall request_has_close_keepalive: −34.8% [−35.4%, −34.6%] with A/A −0.1% [−6.0%, +2.8%] (52910 calls × 20 windows per process)
- wall request_has_close_close: −67.7% [−68.3%, −65.5%] with A/A +0.8% [−1.2%, +2.4%] (26610 calls × 20 windows per process)
