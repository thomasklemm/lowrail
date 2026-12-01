Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 266 | 266 | 1,266,558 | 1,251,325 | −1.2% |
| `GET /items/42?page=2&per_page=20` | 345 | 345 | 1,448,734 | 1,392,760 | −3.9% |
| `GET /ok` | 254 | 254 | 1,195,928 | 1,161,199 | −2.9% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 270 | 270 | 722,267 | 705,787 | −2.3% |
| `GET /items/42?page=2&per_page=20` | 349 | 349 | 856,106 | 798,342 | −6.7% |
| `GET /ok` | 258 | 258 | 693,343 | 676,830 | −2.4% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/ir-pfmemo-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails-pfmemo at f52122049c
- interp GET /items/42: instructions −1.2% with A/A 0.00% (base 1,266,527 / 1,266,589, candidate 1,251,325)
- interp GET /items/42?page=2&per_page=20: instructions −3.9% with A/A 0.06% (base 1,448,279 / 1,449,188, candidate 1,392,760)
- interp GET /ok: instructions −2.9% with A/A 0.04% (base 1,195,667 / 1,196,190, candidate 1,161,199)
- yjit GET /items/42: instructions −2.3% with A/A 0.06% (base 722,494 / 722,041, candidate 705,787), JIT-flat in 6 windows
- yjit GET /items/42?page=2&per_page=20: instructions −6.7% with A/A 0.01% (base 856,065 / 856,146, candidate 798,342), JIT-flat in 6 windows
- yjit GET /ok: instructions −2.4% with A/A 0.03% (base 693,457 / 693,229, candidate 676,830), JIT-flat in 6 windows
