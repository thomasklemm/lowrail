Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session cookie (encrypted)` | 77 | 75 | 162,354 | 147,573 | −9.1% |
| `cookies.signed[]= with options` | – | – | 220,738 | 215,762 | −2.3% |
| `cookies.permanent.signed[]=` | – | – | 150,198 | 144,121 | −4.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cks1/body/CKS1-jar-zjit.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-cks1 at 18cf5776de
- zjit session cookie (encrypted): instructions −9.1% with A/A 0.10% (base 162,270 / 162,438, candidate 147,573), JIT-flat in 6 windows
- zjit cookies.signed[]= with options: objects differ between the two base runs (120, 120)
- zjit cookies.signed[]= with options: instructions −2.3% with A/A 0.20% (base 220,955 / 220,521, candidate 215,762), JIT-flat in 6 windows
- zjit cookies.permanent.signed[]=: objects differ between the two base runs (71, 71)
- zjit cookies.permanent.signed[]=: instructions −4.0% with A/A 0.17% (base 150,073 / 150,323, candidate 144,121), JIT-flat in 6 windows
