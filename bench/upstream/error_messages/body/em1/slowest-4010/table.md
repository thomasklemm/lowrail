Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `model translation` | 69 | 73 | 307,026 | 312,048 | +1.6% |
| `no translation` | 161 | 198 | 807,751 | 975,452 | +20.8% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `model translation` | 69 | 73 | 164,021 | 169,207 | +3.2% |
| `no translation` | 161 | 198 | 455,262 | 544,248 | +19.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/error_messages/body/em1/slowest-4010.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-branch at c2b3e2a970
- interp model translation: instructions +1.6% with A/A 0.02% (base 306,992 / 307,061, candidate 312,048)
- interp no translation: instructions +20.8% with A/A 0.00% (base 807,766 / 807,736, candidate 975,452)
- yjit model translation: instructions +3.2% with A/A 0.24% (base 163,821 / 164,220, candidate 169,207), JIT-flat in 6 windows
- yjit no translation: instructions +19.5% with A/A 0.17% (base 454,886 / 455,638, candidate 544,248), JIT-flat in 6 windows
