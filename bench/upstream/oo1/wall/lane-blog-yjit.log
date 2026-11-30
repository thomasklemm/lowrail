Time per call, Ruby 4.0.10, YJIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `blog GET articles` | 1.856 ms | 1.836 ms | within noise |
| `blog GET article` | 1.796 ms | 1.776 ms | within noise |
| `blog GET article.json` | 521.91 µs | 512.26 µs | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/blog-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall blog GET articles: −1.0% [−2.5%, +0.5%] with A/A −0.8% [−2.3%, +0.5%] (107 calls × 20 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall blog GET article: −1.1% [−2.1%, +0.6%] with A/A −0.2% [−1.8%, +0.8%] (94 calls × 20 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
- wall blog GET article.json: −1.4% [−2.3%, +0.5%] with A/A −0.7% [−1.5%, +0.5%] (332 calls × 20 windows per process), JIT-flat in 90 processes: interval includes 0, no claim
