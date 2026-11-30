Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `blog GET article` | – | – | 8,906,239 | 8,887,186 | within noise |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `blog GET article` | – | – | 6,245,698 | 6,232,485 | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/request-cg/blog-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- interp blog GET article: objects differ between the two base runs (1941.2, 1,941)
- interp blog GET article: instructions −0.2% with A/A 0.34% (base 8,921,543 / 8,890,935, candidate 8,887,186): inside the A/A, no claim
- yjit blog GET article: objects differ between the two base runs (1952.1, 1952.2)
- yjit blog GET article: instructions −0.2% with A/A 0.10% (base 6,242,580 / 6,248,816, candidate 6,232,485): not JIT-flat (base n10 compiled_iseq_count +7, base n10 compiled_block_count +78, candidate n10 compiled_iseq_count +7, …), no claim
