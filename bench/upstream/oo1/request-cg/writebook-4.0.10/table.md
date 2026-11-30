Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `writebook GET books` | – | – | 20,708,016 | 20,977,584 | within noise |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `writebook GET books` | – | – | 15,633,652 | 15,679,458 | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/request-cg/writebook-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- interp writebook GET books: objects differ between the two base runs (4,551, 4,573)
- interp writebook GET books: instructions +1.3% with A/A 19.82% (base 22,759,778 / 18,656,255, candidate 20,977,584): inside the A/A, no claim
- yjit writebook GET books: objects differ between the two base runs (4667.1, 4559.7)
- yjit writebook GET books: instructions +0.3% with A/A 0.01% (base 15,634,295 / 15,633,010, candidate 15,679,458): not JIT-flat (base n10 compiled_iseq_count +11, base n10 compiled_block_count +264, candidate n10 compiled_iseq_count +11, …), no claim
