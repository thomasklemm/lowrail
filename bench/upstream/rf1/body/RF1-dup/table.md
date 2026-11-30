Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `LookupContext#formats = [:html, :json] * 4` | 2 | 2 | 12,440 | 12,477 | +0.3% |
| `LookupContext#formats = [:json]` | 2 | 2 | 8,443 | 8,470 | +0.3% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `LookupContext#formats = [:html, :json] * 4` | 2 | 2 | 9,666 | 9,700 | +0.4% |
| `LookupContext#formats = [:json]` | 2 | 2 | 5,806 | 5,806 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-dup.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- interp LookupContext#formats = [:html, :json] * 4: instructions +0.3% with A/A 0.00% (base 12,440 / 12,440, candidate 12,477)
- interp LookupContext#formats = [:json]: instructions +0.3% with A/A 0.25% (base 8,433 / 8,454, candidate 8,470)
- yjit LookupContext#formats = [:html, :json] * 4: instructions +0.4% with A/A 0.00% (base 9,666 / 9,666, candidate 9,700), JIT-flat in 6 windows
- yjit LookupContext#formats = [:json]: instructions +0.0% with A/A 0.00% (base 5,806 / 5,806, candidate 5,806), JIT-flat in 6 windows: inside the A/A, no claim
