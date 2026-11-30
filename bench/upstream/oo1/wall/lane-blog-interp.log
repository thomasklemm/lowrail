Time per call, Ruby 4.0.10, no JIT, 30 rounds of fresh processes on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `blog GET articles` | 4.450 ms | 4.293 ms | within noise |
| `blog GET article` | 4.207 ms | 3.969 ms | within noise |
| `blog GET article.json` | 1.139 ms | 1.130 ms | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/wall/blog-interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- wall blog GET articles: −0.3% [−4.7%, +5.9%] with A/A +1.0% [−2.2%, +5.7%] (38 calls × 20 windows per process): interval includes 0, no claim
- wall blog GET article: −2.9% [−5.2%, +3.1%] with A/A −0.9% [−3.8%, +5.4%] (41 calls × 20 windows per process): interval includes 0, no claim
- wall blog GET article.json: −0.2% [−1.8%, +0.4%] with A/A −0.0% [−1.0%, +0.8%] (176 calls × 20 windows per process): interval includes 0, no claim
