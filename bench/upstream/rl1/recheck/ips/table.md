benchmark-ips, Ruby 4.0.10, no JIT, best of 3 on one core

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 169.7k i/s | 238.1k i/s | +40.2% |
| `Result#map_rows (20 rows, 13 cols)` | 24.1k i/s | 25.8k i/s | +6.9% |
| `Rl1Item.limit(20).to_a (SQLite)` | 5.7k i/s | 6.0k i/s | +3.9% |
| `_load_from_sql (last column aliased)` | 97.6k i/s | 94.1k i/s | −3.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rl1/recheck/ips.
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/head at 79561d7786
- ips Result#map_rows (1 row, 13 cols): +40.2% with A/A 0.81% (best base 170.4k / 169.1k, candidate 238.1k)
- ips Result#map_rows (20 rows, 13 cols): +6.9% with A/A 0.29% (best base 24.1k / 24.1k, candidate 25.8k)
- ips Rl1Item.limit(20).to_a (SQLite): +3.9% with A/A 2.24% (best base 5.8k / 5.7k, candidate 6.0k)
- ips _load_from_sql (last column aliased): −3.6% with A/A 0.78% (best base 97.2k / 98.0k, candidate 94.1k)
