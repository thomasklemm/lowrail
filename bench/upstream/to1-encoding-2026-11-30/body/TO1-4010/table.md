Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 7 | 6 | 60,340 | 60,284 | −0.1% |
| `hidden_field_tag` | 9 | 8 | 80,289 | 80,288 | within noise |
| `submit_tag` | 13 | 12 | 67,527 | 67,363 | −0.2% |
| `tag.input` | 4 | 3 | 26,821 | 26,772 | −0.2% |
| `image_tag` | 8 | 7 | 61,531 | 61,430 | within noise |
| `f.text_field` | 17 | 16 | 110,280 | 111,183 | +0.8% |
| `f.check_box` | 20 | 18 | 152,593 | 152,954 | +0.2% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 7 | 6 | 35,039 | 34,574 | −1.3% |
| `hidden_field_tag` | 9 | 8 | 48,326 | 47,843 | −1.0% |
| `submit_tag` | 13 | 12 | 38,854 | 38,160 | −1.8% |
| `tag.input` | 4 | 3 | 15,095 | 14,629 | −3.1% |
| `image_tag` | 8 | 7 | 38,745 | 38,347 | −1.0% |
| `f.text_field` | 18 | 17 | 59,064 | 59,314 | +0.4% |
| `f.check_box` | 22 | 20 | 82,953 | 81,891 | −1.3% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/TO1-4010.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-to1 at d25f4c3d16
- interp text_field_tag: instructions −0.1% with A/A 0.03% (base 60,350 / 60,330, candidate 60,284)
- interp hidden_field_tag: instructions −0.0% with A/A 0.16% (base 80,226 / 80,352, candidate 80,288): inside the A/A, no claim
- interp submit_tag: instructions −0.2% with A/A 0.03% (base 67,517 / 67,537, candidate 67,363)
- interp tag.input: instructions −0.2% with A/A 0.04% (base 26,816 / 26,826, candidate 26,772)
- interp image_tag: instructions −0.2% with A/A 0.18% (base 61,587 / 61,475, candidate 61,430): inside the A/A, no claim
- interp f.text_field: instructions +0.8% with A/A 0.04% (base 110,300 / 110,260, candidate 111,183)
- interp f.check_box: instructions +0.2% with A/A 0.03% (base 152,613 / 152,574, candidate 152,954)
- yjit text_field_tag: instructions −1.3% with A/A 0.18% (base 35,070 / 35,007, candidate 34,574), JIT-flat in 6 windows
- yjit hidden_field_tag: instructions −1.0% with A/A 0.22% (base 48,272 / 48,380, candidate 47,843), JIT-flat in 6 windows
- yjit submit_tag: instructions −1.8% with A/A 0.22% (base 38,812 / 38,896, candidate 38,160), JIT-flat in 6 windows
- yjit tag.input: instructions −3.1% with A/A 0.09% (base 15,102 / 15,088, candidate 14,629), JIT-flat in 6 windows
- yjit image_tag: instructions −1.0% with A/A 0.06% (base 38,734 / 38,756, candidate 38,347), JIT-flat in 6 windows
- yjit f.text_field: instructions +0.4% with A/A 0.15% (base 59,109 / 59,018, candidate 59,314), JIT-flat in 6 windows
- yjit f.check_box: instructions −1.3% with A/A 0.04% (base 82,968 / 82,938, candidate 81,891), JIT-flat in 6 windows
exit 0
