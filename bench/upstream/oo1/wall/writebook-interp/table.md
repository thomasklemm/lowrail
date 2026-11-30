Time per call, Ruby 4.0.10, no JIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `writebook GET books` | 7.796 ms | 7.762 ms | within noise |
| `writebook GET book` | 13.283 ms | 13.152 ms | within noise |
| `writebook GET leaf` | 18.441 ms | 18.583 ms | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/writebook-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall writebook GET books: +0.6% [−2.9%, +3.6%] with A/A +1.6% [−3.5%, +6.7%] (26 calls × 20 windows per process): interval includes 0, no claim
- wall writebook GET book: −1.8% [−5.1%, +2.3%] with A/A −0.4% [−1.6%, +9.6%] (15 calls × 20 windows per process): interval includes 0, no claim
- wall writebook GET leaf: −0.5% [−2.6%, +1.7%] with A/A +0.5% [−3.5%, +3.0%] (10 calls × 20 windows per process): interval includes 0, no claim
