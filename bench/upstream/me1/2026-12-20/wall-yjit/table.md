Time per call, Ruby 4.0.10, YJIT, 10 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `encrypt_and_sign (aes-256-gcm)` | 7.75 µs | 6.59 µs | −14.8% |
| `decrypt_and_verify (aes-256-gcm)` | 9.11 µs | 7.51 µs | −18.3% |
| `encrypt_and_sign (aes-256-cbc)` | 13.17 µs | 11.61 µs | −12.3% |
| `decrypt_and_verify (aes-256-cbc)` | 17.91 µs | 15.92 µs | −12.2% |
| `new + 1 encrypt_and_sign (aes-256-gcm)` | 10.42 µs | 11.88 µs | +14.5% |
| `new + 1 decrypt_and_verify (aes-256-gcm)` | 14.05 µs | 13.78 µs | within noise |
| `new + 1 decrypt + 1 encrypt (aes-256-gcm)` | 23.54 µs | 24.54 µs | +4.1% |
| `decrypt_and_verify invalid format (aes-256-gcm)` | 4.53 µs | 2.87 µs | −37.1% |
| `encrypted cookie jar: read + write (current cookies.rb)` | 79.61 µs | 80.53 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/me1/2026-12-20/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at 544db9a9ab
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-me1 at ee30342379
- wall encrypt_and_sign (aes-256-gcm): −14.8% [−17.2%, −13.3%] with A/A −0.4% [−1.9%, +1.6%] (1926 calls × 10 windows per process), JIT-flat in 30 processes
- wall decrypt_and_verify (aes-256-gcm): −18.3% [−20.2%, −16.1%] with A/A −1.2% [−3.9%, +1.6%] (1600 calls × 10 windows per process), JIT-flat in 30 processes
- wall encrypt_and_sign (aes-256-cbc): −12.3% [−13.1%, −11.8%] with A/A −0.2% [−1.9%, +0.9%] (1131 calls × 10 windows per process), JIT-flat in 30 processes
- wall decrypt_and_verify (aes-256-cbc): −12.2% [−14.1%, −10.9%] with A/A −1.8% [−3.4%, +0.4%] (845 calls × 10 windows per process), JIT-flat in 30 processes
- wall new + 1 encrypt_and_sign (aes-256-gcm): +14.5% [+12.8%, +17.9%] with A/A −0.2% [−2.1%, +2.0%] (1467 calls × 10 windows per process), JIT-flat in 30 processes
- wall new + 1 decrypt_and_verify (aes-256-gcm): −2.6% [−4.0%, +1.5%] with A/A −0.2% [−3.6%, +2.2%] (1055 calls × 10 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
- wall new + 1 decrypt + 1 encrypt (aes-256-gcm): +4.1% [+2.0%, +6.1%] with A/A +0.3% [−3.2%, +2.1%] (637 calls × 10 windows per process), JIT-flat in 30 processes
- wall decrypt_and_verify invalid format (aes-256-gcm): −37.1% [−37.8%, −34.8%] with A/A −0.0% [−3.2%, +1.7%] (3344 calls × 10 windows per process), JIT-flat in 30 processes
- wall encrypted cookie jar: read + write (current cookies.rb): +2.0% [−0.2%, +6.4%] with A/A +2.4% [−1.2%, +6.5%] (195 calls × 10 windows per process), JIT-flat in 30 processes: interval includes 0, no claim
