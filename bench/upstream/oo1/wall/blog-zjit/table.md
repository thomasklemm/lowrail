Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `blog GET articles` | 1.901 ms | 1.901 ms | not JIT-flat, no claim |
| `blog GET article` | 1.788 ms | 1.790 ms | not JIT-flat, no claim |
| `blog GET article.json` | 537.27 µs | 540.08 µs | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/blog-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall blog GET articles: +0.3% [−1.1%, +1.6%] with A/A +0.5% [−0.4%, +2.0%] (86 calls × 20 windows per process): not JIT-flat (r1 base2 compiled_iseq_count +2, r1 base2 compiled_side_exit_count +15, r2 base compiled_iseq_count +2, …), no claim
- wall blog GET article: +0.6% [−0.5%, +1.2%] with A/A −0.1% [−1.0%, +1.2%] (104 calls × 20 windows per process): not JIT-flat (r2 base2 compiled_iseq_count +2, r2 base2 compiled_side_exit_count +15, r2 candidate compiled_iseq_count +2, …), no claim
- wall blog GET article.json: +1.0% [−0.1%, +2.2%] with A/A +0.7% [−0.2%, +1.5%] (344 calls × 20 windows per process): not JIT-flat (r1 base compiled_iseq_count +2, r1 base compiled_side_exit_count +15, r1 candidate compiled_iseq_count +2, …), no claim
