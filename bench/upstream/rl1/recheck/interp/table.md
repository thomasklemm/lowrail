Time per call, Ruby 4.0.10, no JIT, 30 rounds of fresh processes on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 5.53 µs | 3.90 µs | −29.5% |
| `Result#map_rows (20 rows, 13 cols)` | 38.55 µs | 36.43 µs | −5.4% |
| `Rl1Item.limit(20).to_a (SQLite)` | 167.76 µs | 165.74 µs | within noise |
| `_load_from_sql (last column aliased)` | 9.73 µs | 10.05 µs | +3.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rl1/recheck/interp.
- Wall: thread CPU time with GC off per window, the 10th-percentile window per process; change = median of every round's candidate / base and candidate / base2, A/A = median of base2 / base, 95% bootstrap intervals resampling rounds
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/head at 79561d7786
- wall Result#map_rows (1 row, 13 cols): −29.5% [−29.8%, −29.2%] with A/A −0.1% [−0.6%, +0.5%] (1781 calls × 6 windows per process)
- wall Result#map_rows (20 rows, 13 cols): −5.4% [−6.0%, −4.4%] with A/A +0.6% [−0.4%, +1.5%] (258 calls × 6 windows per process)
- wall Rl1Item.limit(20).to_a (SQLite): −0.4% [−1.4%, +0.4%] with A/A +0.9% [−0.8%, +2.0%] (62 calls × 6 windows per process): interval includes 0, no claim
- wall _load_from_sql (last column aliased): +3.3% [+2.9%, +3.7%] with A/A −0.0% [−0.9%, +0.8%] (998 calls × 6 windows per process)
