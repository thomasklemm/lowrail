Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, before | Objects, after | Instructions, before | Instructions, after | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42` | 263 | 260 | 742,877 | 734,854 | −1.1% |
| `GET /items/42?page=2&per_page=20` | 342 | 339 | 880,889 | 867,650 | −1.5% |
| `GET /ok` | 252 | 249 | 697,396 | 690,064 | −1.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/rf4_params/ir-nopost-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails at 757c5f2e5f
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rf4/rails-nopost at 8ad04cef7d
- zjit GET /items/42: instructions −1.1% with A/A 0.06% (base 742,665 / 743,090, candidate 734,854), JIT-flat in 6 windows
- zjit GET /items/42?page=2&per_page=20: instructions −1.5% with A/A 0.01% (base 880,828 / 880,950, candidate 867,650), JIT-flat in 6 windows
- zjit GET /ok: instructions −1.1% with A/A 0.11% (base 697,788 / 697,005, candidate 690,064), JIT-flat in 6 windows
