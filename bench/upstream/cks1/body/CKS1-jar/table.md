Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session cookie (encrypted)` | 79 | 77 | 228,912 | 209,698 | −8.4% |
| `cookies.signed[]= with options` | 122 | 120 | 305,165 | 298,882 | −2.1% |
| `cookies.permanent.signed[]=` | – | – | 216,354 | 208,507 | −3.6% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `session cookie (encrypted)` | 79 | 77 | 163,322 | 146,755 | −10.1% |
| `cookies.signed[]= with options` | – | – | 216,425 | 211,041 | −2.5% |
| `cookies.permanent.signed[]=` | – | – | 142,576 | 136,585 | −4.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cks1/body/CKS1-jar.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-cks1 at 18cf5776de
- interp session cookie (encrypted): instructions −8.4% with A/A 0.01% (base 228,896 / 228,928, candidate 209,698)
- interp cookies.signed[]= with options: instructions −2.1% with A/A 0.03% (base 305,115 / 305,216, candidate 298,882)
- interp cookies.permanent.signed[]=: objects differ between the two base runs (73, 73)
- interp cookies.permanent.signed[]=: instructions −3.6% with A/A 0.06% (base 216,417 / 216,291, candidate 208,507)
- yjit session cookie (encrypted): instructions −10.1% with A/A 0.03% (base 163,300 / 163,345, candidate 146,755), JIT-flat in 6 windows
- yjit cookies.signed[]= with options: objects differ between the two base runs (122, 122)
- yjit cookies.signed[]= with options: instructions −2.5% with A/A 0.18% (base 216,233 / 216,617, candidate 211,041), JIT-flat in 6 windows
- yjit cookies.permanent.signed[]=: objects differ between the two base runs (73, 73)
- yjit cookies.permanent.signed[]=: instructions −4.2% with A/A 0.04% (base 142,544 / 142,607, candidate 136,585), JIT-flat in 6 windows
