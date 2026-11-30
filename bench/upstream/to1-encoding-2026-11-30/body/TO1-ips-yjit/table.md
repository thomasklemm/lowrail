benchmark-ips, Ruby 4.0.10, YJIT, best of 3 on one core

| | main | branch | Change |
| --- | ---: | ---: | ---: |
| `text_field_tag` | 230.1k i/s | 225.0k i/s | −2.2% |
| `hidden_field_tag` | 163.8k i/s | 167.3k i/s | +2.2% |
| `submit_tag` | 171.0k i/s | 181.4k i/s | +6.1% |
| `tag.input` | 479.8k i/s | 477.3k i/s | within noise |
| `image_tag` | 196.9k i/s | 195.7k i/s | −0.6% |
| `f.text_field` | 122.8k i/s | 121.2k i/s | −1.4% |
| `f.check_box` | 82.3k i/s | 85.6k i/s | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/to1-encoding-2026-11-30/body/TO1-ips-yjit.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-main-to1 at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-to1 at 3ac4453c8c
- ips text_field_tag: −2.2% with A/A 1.04% (best base 229.0k / 231.3k, candidate 225.0k), JIT-flat in 9 windows
- ips hidden_field_tag: +2.2% with A/A 0.40% (best base 163.4k / 164.1k, candidate 167.3k), JIT-flat in 9 windows
- ips submit_tag: +6.1% with A/A 0.27% (best base 170.8k / 171.2k, candidate 181.4k), JIT-flat in 9 windows
- ips tag.input: −0.5% with A/A 1.38% (best base 476.5k / 483.1k, candidate 477.3k), JIT-flat in 9 windows: inside the A/A, no claim
- ips image_tag: −0.6% with A/A 0.26% (best base 197.1k / 196.6k, candidate 195.7k), JIT-flat in 9 windows
- ips f.text_field: −1.4% with A/A 0.77% (best base 122.4k / 123.3k, candidate 121.2k), JIT-flat in 9 windows
- ips f.check_box: +4.0% with A/A 5.83% (best base 79.9k / 84.7k, candidate 85.6k), JIT-flat in 9 windows: inside the A/A, no claim
