Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `f.text_field, no value` | 18 | 17 | 53,493 | 53,182 | −0.6% |
| `f.text_field, 5 chars` | 18 | 17 | 56,334 | 56,484 | within noise |
| `f.text_field, 11 chars` | 18 | 17 | 57,200 | 56,652 | within noise |
| `f.text_field, 31 chars` | 18 | 17 | 56,970 | 56,916 | within noise |
| `f.text_field, 5 chars, 3 options` | 19 | 18 | 81,485 | 81,115 | −0.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/FTF-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- zjit f.text_field, no value: instructions −0.6% with A/A 0.05% (base 53,506 / 53,480, candidate 53,182), JIT-flat in 6 windows
- zjit f.text_field, 5 chars: instructions +0.3% with A/A 0.48% (base 56,469 / 56,199, candidate 56,484), JIT-flat in 6 windows: inside the A/A, no claim
- zjit f.text_field, 11 chars: instructions −1.0% with A/A 1.24% (base 56,846 / 57,553, candidate 56,652), JIT-flat in 6 windows: inside the A/A, no claim
- zjit f.text_field, 31 chars: instructions −0.1% with A/A 0.10% (base 56,942 / 56,998, candidate 56,916), JIT-flat in 6 windows: inside the A/A, no claim
- zjit f.text_field, 5 chars, 3 options: instructions −0.5% with A/A 0.12% (base 81,532 / 81,438, candidate 81,115), JIT-flat in 6 windows
