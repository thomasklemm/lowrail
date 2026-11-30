Time per call, Ruby 4.1.0dev, ZJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `writebook GET books` | 4.214 ms | 4.112 ms | not JIT-flat, no claim |
| `writebook GET book` | 7.464 ms | 7.513 ms | not JIT-flat, no claim |
| `writebook GET leaf` | 10.193 ms | 10.191 ms | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/writebook-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall writebook GET books: −0.1% [−2.6%, +1.9%] with A/A +3.1% [−2.6%, +9.5%] (37 calls × 20 windows per process): not JIT-flat (r1 candidate compiled_iseq_count +2, r1 candidate compiled_side_exit_count +24, r1 base2 compiled_iseq_count +2, …), no claim
- wall writebook GET book: +0.2% [−2.5%, +3.5%] with A/A +6.4% [−0.9%, +11.9%] (22 calls × 20 windows per process): not JIT-flat (r1 base compiled_iseq_count +2, r1 base compiled_side_exit_count +24, r2 base compiled_iseq_count +2, …), no claim
- wall writebook GET leaf: +0.1% [−1.7%, +2.1%] with A/A +1.1% [−0.7%, +5.3%] (13 calls × 20 windows per process): not JIT-flat (r1 base2 compiled_iseq_count +2, r1 base2 compiled_side_exit_count +24, r3 base compiled_iseq_count +2, …), no claim
