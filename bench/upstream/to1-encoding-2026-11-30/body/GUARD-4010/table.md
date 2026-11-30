Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, nofix | Objects, head | Instructions, nofix | Instructions, head | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 6 | 6 | 59,850 | 60,221 | +0.6% |
| `hidden_field_tag` | 8 | 8 | 79,858 | 80,244 | +0.5% |
| `submit_tag` | 12 | 12 | 67,046 | 67,400 | +0.5% |
| `tag.input` | 3 | 3 | 26,382 | 26,820 | +1.7% |
| `image_tag` | 7 | 7 | 61,001 | 61,413 | +0.7% |
| `f.text_field` | 16 | 16 | 110,617 | 111,334 | +0.6% |
| `f.check_box` | 18 | 18 | 152,094 | 152,536 | +0.3% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, nofix | Objects, head | Instructions, nofix | Instructions, head | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 6 | 6 | 34,434 | 34,589 | within noise |
| `hidden_field_tag` | 8 | 8 | 47,679 | 47,893 | +0.4% |
| `submit_tag` | 12 | 12 | 38,140 | 38,264 | +0.3% |
| `tag.input` | 3 | 3 | 14,518 | 14,597 | +0.5% |
| `image_tag` | 7 | 7 | 38,362 | 38,375 | within noise |
| `f.text_field` | 17 | 17 | 59,080 | 59,361 | +0.5% |
| `f.check_box` | 20 | 20 | 81,881 | 81,804 | −0.1% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/GUARD-4010.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-nofix at d25f4c3d16 (dirty)
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- interp text_field_tag: instructions +0.6% with A/A 0.10% (base 59,879 / 59,821, candidate 60,221)
- interp hidden_field_tag: instructions +0.5% with A/A 0.14% (base 79,802 / 79,914, candidate 80,244)
- interp submit_tag: instructions +0.5% with A/A 0.04% (base 67,034 / 67,058, candidate 67,400)
- interp tag.input: instructions +1.7% with A/A 0.06% (base 26,374 / 26,390, candidate 26,820)
- interp image_tag: instructions +0.7% with A/A 0.03% (base 61,009 / 60,993, candidate 61,413)
- interp f.text_field: instructions +0.6% with A/A 0.02% (base 110,609 / 110,626, candidate 111,334)
- interp f.check_box: instructions +0.3% with A/A 0.14% (base 151,984 / 152,204, candidate 152,536)
- yjit text_field_tag: instructions +0.5% with A/A 0.81% (base 34,574 / 34,294, candidate 34,589), JIT-flat in 6 windows: inside the A/A, no claim
- yjit hidden_field_tag: instructions +0.4% with A/A 0.14% (base 47,646 / 47,712, candidate 47,893), JIT-flat in 6 windows
- yjit submit_tag: instructions +0.3% with A/A 0.26% (base 38,191 / 38,090, candidate 38,264), JIT-flat in 6 windows
- yjit tag.input: instructions +0.5% with A/A 0.07% (base 14,523 / 14,513, candidate 14,597), JIT-flat in 6 windows
- yjit image_tag: instructions +0.0% with A/A 0.05% (base 38,353 / 38,370, candidate 38,375), JIT-flat in 6 windows: inside the A/A, no claim
- yjit f.text_field: instructions +0.5% with A/A 0.37% (base 59,190 / 58,969, candidate 59,361), JIT-flat in 6 windows
- yjit f.check_box: instructions −0.1% with A/A 0.08% (base 81,849 / 81,913, candidate 81,804), JIT-flat in 6 windows
exit 0
