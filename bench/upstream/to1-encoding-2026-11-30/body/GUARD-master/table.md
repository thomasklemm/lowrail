Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, nofix | Objects, head | Instructions, nofix | Instructions, head | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 6 | 6 | 30,906 | 31,082 | +0.6% |
| `hidden_field_tag` | 8 | 8 | 44,924 | 45,029 | +0.2% |
| `submit_tag` | 12 | 12 | 37,500 | 37,661 | +0.4% |
| `tag.input` | 3 | 3 | 13,795 | 13,971 | +1.3% |
| `image_tag` | 7 | 7 | 35,962 | 36,005 | +0.1% |
| `f.text_field` | 17 | 17 | 56,497 | 57,040 | +1.0% |
| `f.check_box` | 20 | 20 | 80,263 | 80,497 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/GUARD-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-nofix at d25f4c3d16 (dirty)
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- zjit text_field_tag: instructions +0.6% with A/A 0.23% (base 30,942 / 30,870, candidate 31,082), JIT-flat in 6 windows
- zjit hidden_field_tag: instructions +0.2% with A/A 0.02% (base 44,927 / 44,920, candidate 45,029), JIT-flat in 6 windows
- zjit submit_tag: instructions +0.4% with A/A 0.07% (base 37,487 / 37,513, candidate 37,661), JIT-flat in 6 windows
- zjit tag.input: instructions +1.3% with A/A 0.35% (base 13,819 / 13,771, candidate 13,971), JIT-flat in 6 windows
- zjit image_tag: instructions +0.1% with A/A 0.07% (base 35,974 / 35,950, candidate 36,005), JIT-flat in 6 windows
- zjit f.text_field: instructions +1.0% with A/A 0.48% (base 56,632 / 56,362, candidate 57,040), JIT-flat in 6 windows
- zjit f.check_box: instructions +0.3% with A/A 0.42% (base 80,434 / 80,093, candidate 80,497), JIT-flat in 6 windows: inside the A/A, no claim
exit 0
