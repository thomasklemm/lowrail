Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 258 | 258 | 1,177,279 | 1,146,399 | −2.6% |
| `GET /items/42` | 270 | 270 | 1,247,681 | 1,217,497 | −2.4% |
| `GET /items/42, Accept: application/json` | 270 | 270 | 1,207,743 | 1,208,772 | +0.1% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /ok` | 262 | 262 | 690,013 | 667,863 | −3.2% |
| `GET /items/42` | 274 | 274 | 719,295 | 697,340 | −3.1% |
| `GET /items/42, Accept: application/json` | 274 | 274 | 687,926 | 688,226 | +0.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf1/body/RF1-floor.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp (not a git checkout; Gemfile points at /home/user/w/rails-main, rails main 8b77cc819b)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/floorapp-rf1 (not a git checkout; Gemfile points at /home/user/w/rails-rf1, b7c28a0972)
- interp GET /ok: instructions −2.6% with A/A 0.06% (base 1,176,923 / 1,177,635, candidate 1,146,399)
- interp GET /items/42: instructions −2.4% with A/A 0.04% (base 1,247,423 / 1,247,939, candidate 1,217,497)
- interp GET /items/42, Accept: application/json: instructions +0.1% with A/A 0.01% (base 1,207,820 / 1,207,666, candidate 1,208,772)
- yjit GET /ok: instructions −3.2% with A/A 0.01% (base 689,979 / 690,048, candidate 667,863), JIT-flat in 6 windows
- yjit GET /items/42: instructions −3.1% with A/A 0.01% (base 719,262 / 719,328, candidate 697,340), JIT-flat in 6 windows
- yjit GET /items/42, Accept: application/json: instructions +0.0% with A/A 0.02% (base 687,850 / 688,002, candidate 688,226), JIT-flat in 6 windows
