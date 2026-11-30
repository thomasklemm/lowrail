Objects and Callgrind instructions per call, Ruby 4.1.0dev, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 7 | 6 | 57,312 | 57,339 | within noise |
| `hidden_field_tag` | 9 | 8 | 77,883 | 77,761 | −0.2% |
| `submit_tag` | 13 | 12 | 66,553 | 66,584 | +0.0% |
| `tag.input` | 4 | 3 | 25,442 | 25,397 | −0.2% |
| `image_tag` | 8 | 7 | 59,034 | 59,001 | within noise |
| `f.text_field` | 17 | 16 | 109,118 | 109,919 | +0.7% |
| `f.check_box` | 20 | 18 | 151,044 | 150,667 | −0.2% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 7 | 6 | 31,319 | 31,080 | −0.8% |
| `hidden_field_tag` | 9 | 8 | 45,291 | 45,004 | −0.6% |
| `submit_tag` | 13 | 12 | 37,891 | 37,653 | −0.6% |
| `tag.input` | 4 | 3 | 14,116 | 13,971 | −1.0% |
| `image_tag` | 8 | 7 | 36,375 | 36,147 | −0.6% |
| `f.text_field` | 18 | 17 | 56,672 | 56,787 | within noise |
| `f.check_box` | 22 | 20 | 81,194 | 80,677 | −0.6% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/TO1-master.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-to1 at d25f4c3d16
- interp text_field_tag: instructions +0.0% with A/A 0.21% (base 57,372 / 57,252, candidate 57,339): inside the A/A, no claim
- interp hidden_field_tag: instructions −0.2% with A/A 0.11% (base 77,842 / 77,924, candidate 77,761)
- interp submit_tag: instructions +0.0% with A/A 0.02% (base 66,547 / 66,560, candidate 66,584)
- interp tag.input: instructions −0.2% with A/A 0.00% (base 25,442 / 25,442, candidate 25,397)
- interp image_tag: instructions −0.1% with A/A 0.13% (base 59,071 / 58,996, candidate 59,001): inside the A/A, no claim
- interp f.text_field: instructions +0.7% with A/A 0.11% (base 109,058 / 109,178, candidate 109,919)
- interp f.check_box: instructions −0.2% with A/A 0.15% (base 150,934 / 151,154, candidate 150,667)
- zjit text_field_tag: instructions −0.8% with A/A 0.10% (base 31,304 / 31,334, candidate 31,080), JIT-flat in 6 windows
- zjit hidden_field_tag: instructions −0.6% with A/A 0.05% (base 45,280 / 45,303, candidate 45,004), JIT-flat in 6 windows
- zjit submit_tag: instructions −0.6% with A/A 0.18% (base 37,925 / 37,857, candidate 37,653), JIT-flat in 6 windows
- zjit tag.input: instructions −1.0% with A/A 0.11% (base 14,124 / 14,108, candidate 13,971), JIT-flat in 6 windows
- zjit image_tag: instructions −0.6% with A/A 0.09% (base 36,359 / 36,391, candidate 36,147), JIT-flat in 6 windows
- zjit f.text_field: instructions +0.2% with A/A 0.84% (base 56,433 / 56,910, candidate 56,787), JIT-flat in 6 windows: inside the A/A, no claim
- zjit f.check_box: instructions −0.6% with A/A 0.23% (base 81,099 / 81,289, candidate 80,677), JIT-flat in 6 windows
exit 0
