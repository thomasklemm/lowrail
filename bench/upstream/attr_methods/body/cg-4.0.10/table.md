Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `define_attribute_methods (10 columns)` | 1,717 | 1,532 | 9,898,840 | 9,301,742 | −6.0% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `define_attribute_methods (10 columns)` | 1,719 | 1,534 | 11,037,759 | 10,488,715 | not JIT-flat, no claim |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/attr_methods/body/cg-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/rails-cand at e97b531a7c
- interp define_attribute_methods (10 columns): instructions −6.0% with A/A 0.02% (base 9,898,058 / 9,899,621, candidate 9,301,742)
- yjit define_attribute_methods (10 columns): instructions −5.0% with A/A 0.04% (base 11,039,823 / 11,035,695, candidate 10,488,715): not JIT-flat (base n200 compiled_block_count +3227, base n200 invalidation_count +3200, candidate n200 compiled_block_count +3224, …), no claim
