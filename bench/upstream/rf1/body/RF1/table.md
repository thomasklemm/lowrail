Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, Accept: */*` | 388 | 388 | 1,484,522 | 1,456,031 | −1.9% |
| `GET /items/42, Accept: application/json` | 388 | 388 | 1,444,986 | 1,442,965 | −0.1% |
| `LookupContext#formats = ["*/*"]` | 4 | 4 | 48,851 | 19,080 | −60.9% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42, Accept: */*` | 391 | 391 | 989,374 | 966,276 | −2.3% |
| `GET /items/42, Accept: application/json` | 391 | 391 | 958,520 | 957,859 | −0.1% |
| `LookupContext#formats = ["*/*"]` | 4 | 4 | 38,112 | 15,956 | −58.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-rf1 at b7c28a0972
- interp GET /items/42, Accept: */*: instructions −1.9% with A/A 0.12% (base 1,483,625 / 1,485,418, candidate 1,456,031)
- interp GET /items/42, Accept: application/json: instructions −0.1% with A/A 0.03% (base 1,444,751 / 1,445,222, candidate 1,442,965)
- interp LookupContext#formats = ["*/*"]: instructions −60.9% with A/A 0.31% (base 48,774 / 48,928, candidate 19,080)
- yjit GET /items/42, Accept: */*: instructions −2.3% with A/A 0.00% (base 989,366 / 989,382, candidate 966,276), JIT-flat in 6 windows
- yjit GET /items/42, Accept: application/json: instructions −0.1% with A/A 0.02% (base 958,423 / 958,617, candidate 957,859), JIT-flat in 6 windows
- yjit LookupContext#formats = ["*/*"]: instructions −58.1% with A/A 0.04% (base 38,104 / 38,121, candidate 15,956), JIT-flat in 6 windows
