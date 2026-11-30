Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session write` | – | – | 1,042,786 | 1,032,973 | −0.9% |
| `signed cookie write` | – | – | 979,335 | 971,595 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cks1/body/CKS1-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-cks1 at 18cf5776de
- zjit session write: objects differ between the two base runs (440.2, 440.4)
- zjit session write: instructions −0.9% with A/A 0.15% (base 1,043,572 / 1,042,000, candidate 1,032,973), JIT-flat in 6 windows
- zjit signed cookie write: objects differ between the two base runs (431, 431)
- zjit signed cookie write: instructions −0.8% with A/A 1.01% (base 974,407 / 984,263, candidate 971,595), JIT-flat in 6 windows: inside the A/A, no claim
