Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `text_field_tag` | 3.65 µs | 3.60 µs | −0.9% |
| `hidden_field_tag` | 5.48 µs | 5.44 µs | within noise |
| `submit_tag` | 4.86 µs | 4.88 µs | +0.9% |
| `tag.input` | 1.83 µs | 1.81 µs | −1.0% |
| `image_tag` | 4.33 µs | 4.32 µs | within noise |
| `f.text_field` | 7.45 µs | 7.48 µs | +0.9% |
| `f.check_box` | 10.62 µs | 10.54 µs | −0.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/TO1-wall-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- wall text_field_tag: −0.9% [−1.6%, −0.6%] with A/A −0.1% [−0.9%, +0.5%] (13411 calls × 30 windows per process), JIT-flat in 90 processes
- wall hidden_field_tag: −0.5% [−1.3%, +0.2%] with A/A −0.1% [−0.4%, +0.6%] (9401 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall submit_tag: +0.9% [+0.5%, +1.6%] with A/A +0.1% [−0.7%, +0.7%] (10380 calls × 30 windows per process), JIT-flat in 90 processes
- wall tag.input: −1.0% [−1.7%, −0.5%] with A/A −0.3% [−0.9%, +0.9%] (26374 calls × 30 windows per process), JIT-flat in 90 processes
- wall image_tag: −0.1% [−0.9%, +0.3%] with A/A −0.0% [−0.8%, +0.6%] (11086 calls × 30 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall f.text_field: +0.9% [+0.3%, +1.3%] with A/A +0.1% [−0.9%, +1.1%] (6854 calls × 30 windows per process), JIT-flat in 90 processes
- wall f.check_box: −0.6% [−0.9%, −0.1%] with A/A +0.4% [−0.7%, +0.8%] (4695 calls × 30 windows per process), JIT-flat in 90 processes
exit 0
