Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session write` | – | – | 1,622,505 | 1,613,790 | within noise |
| `signed cookie write` | – | – | 1,551,944 | 1,537,289 | −0.9% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session write` | – | – | 1,019,706 | 1,000,884 | −1.8% |
| `signed cookie write` | – | – | 960,649 | 962,604 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cks1/body/CKS1.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-cks1 at 18cf5776de
- interp session write: objects differ between the two base runs (447.2, 436.2)
- interp session write: instructions −0.5% with A/A 1.38% (base 1,611,316 / 1,633,693, candidate 1,613,790): inside the A/A, no claim
- interp signed cookie write: objects differ between the two base runs (438, 427)
- interp signed cookie write: instructions −0.9% with A/A 0.43% (base 1,548,599 / 1,555,288, candidate 1,537,289)
- yjit session write: objects differ between the two base runs (449.2, 442)
- yjit session write: instructions −1.8% with A/A 1.26% (base 1,026,110 / 1,013,303, candidate 1,000,884), JIT-flat in 6 windows
- yjit signed cookie write: objects differ between the two base runs (440, 433)
- yjit signed cookie write: instructions +0.2% with A/A 1.89% (base 951,576 / 969,723, candidate 962,604), JIT-flat in 6 windows: inside the A/A, no claim
