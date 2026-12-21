Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 7 | 5 | 46,636 | 30,412 | −34.8% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Result#map_rows (1 row, 13 cols)` | 7 | 5 | 22,322 | 10,898 | −51.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rl1/recheck/ir.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/head at 79561d7786
- interp Result#map_rows (1 row, 13 cols): instructions −34.8% with A/A 0.00% (base 46,637 / 46,636, candidate 30,412)
- yjit Result#map_rows (1 row, 13 cols): instructions −51.2% with A/A 0.00% (base 22,322 / 22,322, candidate 10,898), JIT-flat in 6 windows
