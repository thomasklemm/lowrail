Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `f.text_field, no value` | 17 | 16 | 105,396 | 104,956 | within noise |
| `f.text_field, 5 chars` | 17 | 16 | 110,550 | 111,067 | +0.5% |
| `f.text_field, 11 chars` | 17 | 16 | 111,245 | 111,559 | +0.3% |
| `f.text_field, 31 chars` | 17 | 16 | 111,720 | 112,003 | +0.3% |
| `f.text_field, 5 chars, 3 options` | 18 | 17 | 152,793 | 152,262 | within noise |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `f.text_field, no value` | 18 | 17 | 56,338 | 55,603 | −1.3% |
| `f.text_field, 5 chars` | 18 | 17 | 59,541 | 59,478 | within noise |
| `f.text_field, 11 chars` | 18 | 17 | 60,100 | 59,012 | −1.8% |
| `f.text_field, 31 chars` | 18 | 17 | 59,977 | 59,396 | −1.0% |
| `f.text_field, 5 chars, 3 options` | 19 | 18 | 85,080 | 85,085 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/FTF-4010.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- interp f.text_field, no value: instructions −0.4% with A/A 1.01% (base 104,863 / 105,929, candidate 104,956): inside the A/A, no claim
- interp f.text_field, 5 chars: instructions +0.5% with A/A 0.06% (base 110,581 / 110,520, candidate 111,067)
- interp f.text_field, 11 chars: instructions +0.3% with A/A 0.14% (base 111,166 / 111,324, candidate 111,559)
- interp f.text_field, 31 chars: instructions +0.3% with A/A 0.15% (base 111,803 / 111,638, candidate 112,003)
- interp f.text_field, 5 chars, 3 options: instructions −0.3% with A/A 0.53% (base 152,389 / 153,198, candidate 152,262): inside the A/A, no claim
- yjit f.text_field, no value: instructions −1.3% with A/A 0.02% (base 56,331 / 56,345, candidate 55,603), JIT-flat in 6 windows
- yjit f.text_field, 5 chars: instructions −0.1% with A/A 0.64% (base 59,351 / 59,730, candidate 59,478), JIT-flat in 6 windows: inside the A/A, no claim
- yjit f.text_field, 11 chars: instructions −1.8% with A/A 0.35% (base 60,206 / 59,994, candidate 59,012), JIT-flat in 6 windows
- yjit f.text_field, 31 chars: instructions −1.0% with A/A 0.25% (base 59,902 / 60,053, candidate 59,396), JIT-flat in 6 windows
- yjit f.text_field, 5 chars, 3 options: instructions +0.0% with A/A 0.34% (base 84,935 / 85,225, candidate 85,085), JIT-flat in 6 windows: inside the A/A, no claim
