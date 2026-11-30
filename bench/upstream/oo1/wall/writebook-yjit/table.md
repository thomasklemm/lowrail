Time per call, Ruby 4.0.10, YJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `writebook GET books` | 3.799 ms | 3.790 ms | not JIT-flat, no claim |
| `writebook GET book` | 6.788 ms | 6.804 ms | not JIT-flat, no claim |
| `writebook GET leaf` | 9.407 ms | 9.583 ms | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/writebook-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall writebook GET books: +1.3% [−2.2%, +4.4%] with A/A −0.5% [−3.4%, +1.8%] (45 calls × 20 windows per process): not JIT-flat (r1 base compiled_iseq_count +3, r1 base compiled_block_count +56, r1 base2 compiled_iseq_count +11, …), no claim
- wall writebook GET book: −1.2% [−4.7%, +5.1%] with A/A −2.3% [−7.0%, +3.8%] (26 calls × 20 windows per process): not JIT-flat (r1 candidate compiled_iseq_count +118, r1 candidate compiled_block_count +1593, r2 base compiled_iseq_count +48, …), no claim
- wall writebook GET leaf: +0.8% [−0.8%, +2.1%] with A/A −0.8% [−3.2%, +1.0%] (17 calls × 20 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
