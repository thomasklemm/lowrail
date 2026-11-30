Objects and Callgrind instructions per call, Ruby 4.0.10, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 4,506 | 4,011 | −11.0% |
| `config.asset_host` | 0 | 0 | 6,624 | 6,130 | −7.5% |

Objects and Callgrind instructions per call, Ruby 4.0.10, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 2,802 | 2,703 | −3.5% |
| `config.asset_host` | 0 | 0 | 4,598 | 4,499 | −2.2% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/cg-4.0.10.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- interp config[:asset_host]: instructions −11.0% with A/A 0.04% (base 4,505 / 4,507, candidate 4,011)
- interp config.asset_host: instructions −7.5% with A/A 0.00% (base 6,624 / 6,624, candidate 6,130)
- yjit config[:asset_host]: instructions −3.5% with A/A 0.07% (base 2,803 / 2,801, candidate 2,703), JIT-flat in 6 windows
- yjit config.asset_host: instructions −2.2% with A/A 0.04% (base 4,599 / 4,597, candidate 4,499), JIT-flat in 6 windows
