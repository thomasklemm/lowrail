Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 263 | 263 | 742,507 | 728,738 | −1.9% |
| `GET /items/42?page=2&per_page=20` | 342 | 342 | 881,048 | 814,598 | −7.5% |
| `GET /ok` | 252 | 252 | 697,751 | 682,826 | −2.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/ir-pfmemo-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails-pfmemo at f52122049c
- zjit GET /items/42: instructions −1.9% with A/A 0.03% (base 742,396 / 742,618, candidate 728,738), JIT-flat in 6 windows
- zjit GET /items/42?page=2&per_page=20: instructions −7.5% with A/A 0.04% (base 881,226 / 880,870, candidate 814,598), JIT-flat in 6 windows
- zjit GET /ok: instructions −2.1% with A/A 0.04% (base 697,901 / 697,600, candidate 682,826), JIT-flat in 6 windows
