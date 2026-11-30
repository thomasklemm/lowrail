Time per call, Ruby 4.0.10, YJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `text_field_tag` | 4.10 µs | 4.02 µs | within noise |
| `hidden_field_tag` | 5.64 µs | 5.53 µs | within noise |
| `submit_tag` | 5.09 µs | 5.04 µs | within noise |
| `tag.input` | 1.89 µs | 1.82 µs | within noise |
| `image_tag` | 4.74 µs | 4.70 µs | −0.8% |
| `f.text_field` | 7.56 µs | 7.65 µs | +1.4% |
| `f.check_box` | 11.15 µs | 11.13 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/TO1-wall-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- wall text_field_tag: −2.1% [−2.5%, −1.4%] with A/A +1.6% [+0.3%, +2.5%] (12229 calls × 30 windows per process), JIT-flat in 90 processes: A/A interval excludes 0, no claim
- wall hidden_field_tag: −1.4% [−1.8%, −0.7%] with A/A +0.8% [+0.2%, +2.3%] (8660 calls × 30 windows per process), JIT-flat in 90 processes: A/A interval excludes 0, no claim
- wall submit_tag: −1.1% [−2.8%, +0.1%] with A/A +0.6% [−0.6%, +1.4%] (9801 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall tag.input: −3.2% [−4.1%, −2.0%] with A/A +1.1% [+0.3%, +2.2%] (26354 calls × 30 windows per process), JIT-flat in 90 processes: A/A interval excludes 0, no claim
- wall image_tag: −0.8% [−1.7%, −0.2%] with A/A +0.2% [−0.4%, +1.6%] (10673 calls × 30 windows per process), JIT-flat in 90 processes
- wall f.text_field: +1.4% [+0.0%, +1.9%] with A/A +0.1% [−0.8%, +1.0%] (6581 calls × 30 windows per process), JIT-flat in 90 processes
- wall f.check_box: −0.7% [−1.0%, +0.3%] with A/A +0.5% [−0.1%, +0.8%] (4495 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
exit 0
