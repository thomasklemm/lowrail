Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 266 | 263 | 1,266,090 | 1,246,293 | −1.6% |
| `GET /items/42?page=2&per_page=20` | 345 | 342 | 1,438,373 | 1,427,761 | within noise |
| `GET /ok` | 254 | 251 | 1,196,354 | 1,176,253 | −1.7% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 270 | 267 | 721,628 | 711,325 | −1.4% |
| `GET /items/42?page=2&per_page=20` | 349 | 346 | 857,009 | 846,542 | −1.2% |
| `GET /ok` | 258 | 255 | 693,309 | 682,167 | −1.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/ir-nopost-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rf4/rails-nopost at 8ad04cef7d
- interp GET /items/42: instructions −1.6% with A/A 0.11% (base 1,265,379 / 1,266,801, candidate 1,246,293)
- interp GET /items/42?page=2&per_page=20: instructions −0.7% with A/A 1.49% (base 1,449,085 / 1,427,662, candidate 1,427,761): inside the A/A, no claim
- interp GET /ok: instructions −1.7% with A/A 0.03% (base 1,196,515 / 1,196,192, candidate 1,176,253)
- yjit GET /items/42: instructions −1.4% with A/A 0.07% (base 721,898 / 721,359, candidate 711,325), JIT-flat in 6 windows
- yjit GET /items/42?page=2&per_page=20: instructions −1.2% with A/A 0.05% (base 857,227 / 856,790, candidate 846,542), JIT-flat in 6 windows
- yjit GET /ok: instructions −1.6% with A/A 0.09% (base 692,980 / 693,637, candidate 682,167), JIT-flat in 6 windows
