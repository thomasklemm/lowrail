Objects and Callgrind instructions per call, Ruby 4.1.0dev, no JIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 4,722 | 4,251 | −10.0% |
| `config.asset_host` | 0 | 0 | 6,666 | 6,195 | −7.1% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, YJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 2,899 | 2,800 | −3.4% |
| `config.asset_host` | 0 | 0 | 4,551 | 4,451 | −2.2% |

Objects and Callgrind instructions per call, Ruby 4.1.0dev, ZJIT

| | Objects, main | Objects, branch | Instructions, main | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `config[:asset_host]` | 0 | 0 | 4,178 | 2,904 | −30.5% |
| `config.asset_host` | 0 | 0 | 5,905 | 4,633 | −21.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/oo1/body/cg-master-0d399335b7.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_time_ns unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1-base at 8b77cc819b
- candidate: ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux], /home/user/w/rails-oo1 at 4015d10270
- interp config[:asset_host]: instructions −10.0% with A/A 0.04% (base 4,721 / 4,723, candidate 4,251)
- interp config.asset_host: instructions −7.1% with A/A 0.03% (base 6,667 / 6,665, candidate 6,195)
- yjit config[:asset_host]: instructions −3.4% with A/A 0.00% (base 2,899 / 2,899, candidate 2,800), JIT-flat in 6 windows
- yjit config.asset_host: instructions −2.2% with A/A 0.04% (base 4,550 / 4,552, candidate 4,451), JIT-flat in 6 windows
- zjit config[:asset_host]: instructions −30.5% with A/A 0.00% (base 4,178 / 4,178, candidate 2,904), JIT-flat in 6 windows
- zjit config.asset_host: instructions −21.5% with A/A 0.00% (base 5,905 / 5,905, candidate 4,633), JIT-flat in 6 windows
