Time per call, Ruby 4.0.10, YJIT, 4 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `encrypt_and_sign (aes-256-gcm)` | 7.57 µs | 6.33 µs | within noise |
| `decrypt_and_verify (aes-256-gcm)` | 8.91 µs | 7.28 µs | within noise |
| `encrypt_and_sign (aes-256-cbc)` | 12.95 µs | 11.36 µs | within noise |
| `decrypt_and_verify (aes-256-cbc)` | 17.34 µs | 15.22 µs | within noise |
| `new + 1 decrypt_and_verify (aes-256-gcm)` | 13.48 µs | 13.51 µs | within noise |
| `new + 1 decrypt + 1 encrypt (aes-256-gcm)` | 23.09 µs | 24.11 µs | within noise |
| `decrypt_and_verify invalid format (aes-256-gcm)` | 4.40 µs | 2.81 µs | within noise |
| `encrypted cookie jar: read + write (current cookies.rb)` | 76.44 µs | 76.68 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/antigravity/thomasklemm/lowrail/bench/upstream/me1/2026-12-19/wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails at e2123ef5d6
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/antigravity/rails-wt-me1 at 8dcb82c1e4
- wall encrypt_and_sign (aes-256-gcm): −15.8% [−17.4%, −14.1%] with A/A −0.4% [−3.5%, +2.6%] (2656 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall decrypt_and_verify (aes-256-gcm): −17.6% [−18.3%, −16.5%] with A/A +2.4% [−2.2%, +6.2%] (2231 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall encrypt_and_sign (aes-256-cbc): −11.3% [−15.4%, −10.7%] with A/A +0.2% [−5.1%, +2.9%] (1562 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall decrypt_and_verify (aes-256-cbc): −11.7% [−13.3%, −10.1%] with A/A −0.3% [−1.4%, +4.8%] (1146 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall new + 1 decrypt_and_verify (aes-256-gcm): +1.0% [+0.2%, +1.0%] with A/A +2.2% [−0.7%, +4.7%] (1463 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall new + 1 decrypt + 1 encrypt (aes-256-gcm): +5.0% [+4.2%, +5.7%] with A/A +2.1% [−2.0%, +5.8%] (871 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall decrypt_and_verify invalid format (aes-256-gcm): −35.7% [−36.5%, −35.3%] with A/A +0.7% [−3.5%, +4.7%] (4686 calls × 15 windows per process), JIT-flat in 12 processes: fewer than 10 rounds, no claim
- wall encrypted cookie jar: read + write (current cookies.rb): −0.7% [−0.9%, +2.1%] with A/A +4.7% [+0.3%, +5.2%] (275 calls × 15 windows per process), JIT-flat in 12 processes: A/A interval excludes 0, no claim
