Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 0 | 0 | 5,350 | 4,652 | −13.0% |
| `view config.asset_host` | 0 | 0 | 8,959 | 8,025 | −10.4% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 0 | 0 | 3,618 | 3,452 | −4.6% |
| `view config.asset_host` | 0 | 0 | 6,566 | 6,338 | −3.5% |

Objects and Callgrind instructions per call, Ruby 4.0.10, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `controller config[:allow_forgery_protection]` | 0 | 0 | 5,108 | 3,925 | −23.2% |
| `view config.asset_host` | 0 | 0 | 8,205 | 6,650 | −19.0% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/v2/body/cg-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at eeab6b0037
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at a804b8a707
- interp controller config[:allow_forgery_protection]: instructions −13.0% with A/A 0.04% (base 5,349 / 5,351, candidate 4,652)
- interp view config.asset_host: instructions −10.4% with A/A 0.00% (base 8,959 / 8,959, candidate 8,025)
- yjit controller config[:allow_forgery_protection]: instructions −4.6% with A/A 0.00% (base 3,618 / 3,618, candidate 3,452), JIT-flat in 6 windows
- yjit view config.asset_host: instructions −3.5% with A/A 0.00% (base 6,566 / 6,566, candidate 6,338), JIT-flat in 6 windows
- zjit controller config[:allow_forgery_protection]: instructions −23.2% with A/A 0.00% (base 5,108 / 5,108, candidate 3,925), JIT-flat in 6 windows
- zjit view config.asset_host: instructions −19.0% with A/A 0.02% (base 8,204 / 8,206, candidate 6,650), JIT-flat in 6 windows
