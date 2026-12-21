Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `expand_from_hash (1 key)` | 6 | 4 | 38,244 | 37,806 | −1.1% |
| `expand_from_hash (2 keys)` | 10 | 7 | 76,843 | 76,417 | −0.6% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `expand_from_hash (1 key)` | – | – | 14,927 | 13,758 | −7.8% |
| `expand_from_hash (2 keys)` | 10 | 7 | 27,891 | 26,256 | −5.9% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/pb1/recheck/ir.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/base at 4f118f79db
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/workspace/repo/.amp/in/orb-backup/rails at 5b8929ba67
- interp expand_from_hash (1 key): instructions −1.1% with A/A 0.17% (base 38,212 / 38,276, candidate 37,806)
- interp expand_from_hash (2 keys): instructions −0.6% with A/A 0.24% (base 76,749 / 76,937, candidate 76,417)
- yjit expand_from_hash (1 key): objects differ between the two base runs (6, 6)
- yjit expand_from_hash (1 key): instructions −7.8% with A/A 0.18% (base 14,913 / 14,940, candidate 13,758), JIT-flat in 6 windows
- yjit expand_from_hash (2 keys): instructions −5.9% with A/A 0.33% (base 27,937 / 27,845, candidate 26,256), JIT-flat in 6 windows
