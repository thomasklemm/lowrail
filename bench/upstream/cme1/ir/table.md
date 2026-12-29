Objects and Callgrind instructions per call, base and candidate Ruby, no JIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `iseq simple` | 0 | 0 | 1,130 | 1,130 | within noise |
| `iseq optional` | 0 | 0 | 1,214 | 1,214 | within noise |
| `iseq keyword` | 0 | 0 | 1,415 | 1,415 | within noise |
| `iseq splat` | 0 | 0 | 1,432 | 1,435 | +0.2% |
| `iseq kw splat` | 0 | 0 | 1,798 | 1,801 | +0.2% |
| `cfunc` | 0 | 0 | 966 | 966 | within noise |
| `cfunc splat` | 1 | 1 | 2,690 | 2,696 | +0.2% |
| `cfunc kw splat` | 0 | 0 | 1,634 | 1,637 | +0.2% |
| `bmethod block` | 0 | 0 | 1,306 | 1,306 | within noise |
| `bmethod symbol` | 0 | 0 | 1,676 | 1,677 | +0.1% |
| `attr_reader` | 0 | 0 | 1,042 | 1,048 | +0.6% |
| `attr_writer` | 0 | 0 | 1,119 | 1,119 | within noise |
| `Struct reader` | 0 | 0 | 999 | 999 | within noise |
| `Struct writer` | 0 | 0 | 1,067 | 1,069 | +0.2% |
| `attr_reader splat` | 1 | 1 | 1,473 | 1,474 | +0.1% |
| `Struct writer splat` | 0 | 0 | 1,640 | 1,632 | −0.5% |

Objects and Callgrind instructions per call, base and candidate Ruby, YJIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `iseq simple` | 0 | 0 | 891 | 891 | within noise |
| `iseq optional` | 0 | 0 | 929 | 929 | within noise |
| `iseq keyword` | 0 | 0 | 927 | 927 | within noise |
| `iseq splat` | 0 | 0 | 990 | 990 | within noise |
| `iseq kw splat` | 0 | 0 | 1,785 | 1,786 | +0.1% |
| `cfunc` | 0 | 0 | 898 | 898 | within noise |
| `cfunc splat` | 1 | 1 | 2,537 | 2,537 | within noise |
| `cfunc kw splat` | 0 | 0 | 1,553 | 1,556 | +0.2% |
| `bmethod block` | 0 | 0 | 894 | 894 | within noise |
| `bmethod symbol` | 0 | 0 | 1,670 | 1,671 | +0.1% |
| `attr_reader` | 0 | 0 | 893 | 893 | within noise |
| `attr_writer` | 0 | 0 | 897 | 897 | within noise |
| `Struct reader` | 0 | 0 | 891 | 891 | within noise |
| `Struct writer` | 0 | 0 | 898 | 898 | within noise |
| `attr_reader splat` | 1 | 1 | 1,021 | 1,021 | within noise |
| `Struct writer splat` | 0 | 0 | 1,635 | 1,627 | −0.5% |

Objects and Callgrind instructions per call, base and candidate Ruby, ZJIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `iseq simple` | 0 | 0 | 923 | 923 | within noise |
| `iseq optional` | 0 | 0 | 923 | 923 | within noise |
| `iseq keyword` | 0 | 0 | 923 | 923 | within noise |
| `iseq splat` | 0 | 0 | 1,022 | 1,022 | within noise |
| `iseq kw splat` | 0 | 0 | 1,833 | 1,836 | +0.2% |
| `cfunc` | 0 | 0 | 932 | 932 | within noise |
| `cfunc splat` | 1 | 1 | 2,716 | 2,722 | +0.2% |
| `cfunc kw splat` | 0 | 0 | 1,601 | 1,604 | +0.2% |
| `bmethod block` | 0 | 0 | 923 | 923 | within noise |
| `bmethod symbol` | 0 | 0 | 1,696 | 1,697 | +0.1% |
| `attr_reader` | 0 | 0 | 927 | 927 | within noise |
| `attr_writer` | 0 | 0 | 927 | 927 | within noise |
| `Struct reader` | 0 | 0 | 924 | 924 | within noise |
| `Struct writer` | 0 | 0 | 927 | 927 | within noise |
| `attr_reader splat` | 1 | 1 | 1,392 | 1,393 | +0.1% |
| `Struct writer splat` | 0 | 0 | 1,656 | 1,648 | −0.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cme1/ir.
- JIT-flat: compiled_iseq_count, compiled_block_count, invalidation_count; compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.2.0dev (2026-12-29T12:41:29Z master cb3a5a3d12) +PRISM [x86_64-linux]
- candidate: ruby 4.2.0dev (2026-12-29T13:37:23Z keep-cme-across-ar.. 2a42d169a4) +PRISM [x86_64-linux]
- interp iseq simple: instructions +0.0% with A/A 0.00% (base 1,130 / 1,130, candidate 1,130): inside the A/A, no claim
- interp iseq optional: instructions +0.0% with A/A 0.00% (base 1,214 / 1,214, candidate 1,214): inside the A/A, no claim
- interp iseq keyword: instructions +0.0% with A/A 0.00% (base 1,415 / 1,415, candidate 1,415): inside the A/A, no claim
- interp iseq splat: instructions +0.2% with A/A 0.00% (base 1,432 / 1,432, candidate 1,435)
- interp iseq kw splat: instructions +0.2% with A/A 0.00% (base 1,798 / 1,798, candidate 1,801)
- interp cfunc: instructions +0.0% with A/A 0.00% (base 966 / 966, candidate 966): inside the A/A, no claim
- interp cfunc splat: instructions +0.2% with A/A 0.00% (base 2,690 / 2,690, candidate 2,696)
- interp cfunc kw splat: instructions +0.2% with A/A 0.00% (base 1,634 / 1,634, candidate 1,637)
- interp bmethod block: instructions +0.0% with A/A 0.00% (base 1,306 / 1,306, candidate 1,306): inside the A/A, no claim
- interp bmethod symbol: instructions +0.1% with A/A 0.00% (base 1,676 / 1,676, candidate 1,677)
- interp attr_reader: instructions +0.6% with A/A 0.00% (base 1,042 / 1,042, candidate 1,048)
- interp attr_writer: instructions +0.0% with A/A 0.00% (base 1,119 / 1,119, candidate 1,119): inside the A/A, no claim
- interp Struct reader: instructions +0.0% with A/A 0.00% (base 999 / 999, candidate 999): inside the A/A, no claim
- interp Struct writer: instructions +0.2% with A/A 0.00% (base 1,067 / 1,067, candidate 1,069)
- interp attr_reader splat: instructions +0.1% with A/A 0.00% (base 1,473 / 1,473, candidate 1,474)
- interp Struct writer splat: instructions −0.5% with A/A 0.00% (base 1,640 / 1,640, candidate 1,632)
- yjit iseq simple: instructions +0.0% with A/A 0.00% (base 891 / 891, candidate 891), JIT-flat in 6 windows: inside the A/A, no claim
- yjit iseq optional: instructions +0.0% with A/A 0.00% (base 929 / 929, candidate 929), JIT-flat in 6 windows: inside the A/A, no claim
- yjit iseq keyword: instructions +0.0% with A/A 0.00% (base 927 / 927, candidate 927), JIT-flat in 6 windows: inside the A/A, no claim
- yjit iseq splat: instructions +0.0% with A/A 0.00% (base 990 / 990, candidate 990), JIT-flat in 6 windows: inside the A/A, no claim
- yjit iseq kw splat: instructions +0.1% with A/A 0.00% (base 1,785 / 1,785, candidate 1,786), JIT-flat in 6 windows
- yjit cfunc: instructions +0.0% with A/A 0.00% (base 898 / 898, candidate 898), JIT-flat in 6 windows: inside the A/A, no claim
- yjit cfunc splat: instructions +0.0% with A/A 0.00% (base 2,537 / 2,537, candidate 2,537), JIT-flat in 6 windows: inside the A/A, no claim
- yjit cfunc kw splat: instructions +0.2% with A/A 0.00% (base 1,553 / 1,553, candidate 1,556), JIT-flat in 6 windows
- yjit bmethod block: instructions +0.0% with A/A 0.00% (base 894 / 894, candidate 894), JIT-flat in 6 windows: inside the A/A, no claim
- yjit bmethod symbol: instructions +0.1% with A/A 0.00% (base 1,670 / 1,670, candidate 1,671), JIT-flat in 6 windows
- yjit attr_reader: instructions +0.0% with A/A 0.00% (base 893 / 893, candidate 893), JIT-flat in 6 windows: inside the A/A, no claim
- yjit attr_writer: instructions +0.0% with A/A 0.00% (base 897 / 897, candidate 897), JIT-flat in 6 windows: inside the A/A, no claim
- yjit Struct reader: instructions +0.0% with A/A 0.00% (base 891 / 891, candidate 891), JIT-flat in 6 windows: inside the A/A, no claim
- yjit Struct writer: instructions +0.0% with A/A 0.00% (base 898 / 898, candidate 898), JIT-flat in 6 windows: inside the A/A, no claim
- yjit attr_reader splat: instructions +0.0% with A/A 0.00% (base 1,021 / 1,021, candidate 1,021), JIT-flat in 6 windows: inside the A/A, no claim
- yjit Struct writer splat: instructions −0.5% with A/A 0.00% (base 1,635 / 1,635, candidate 1,627), JIT-flat in 6 windows
- zjit iseq simple: instructions +0.0% with A/A 0.00% (base 923 / 923, candidate 923), JIT-flat in 6 windows: inside the A/A, no claim
- zjit iseq optional: instructions +0.0% with A/A 0.00% (base 923 / 923, candidate 923), JIT-flat in 6 windows: inside the A/A, no claim
- zjit iseq keyword: instructions +0.0% with A/A 0.00% (base 923 / 923, candidate 923), JIT-flat in 6 windows: inside the A/A, no claim
- zjit iseq splat: instructions +0.0% with A/A 0.00% (base 1,022 / 1,022, candidate 1,022), JIT-flat in 6 windows: inside the A/A, no claim
- zjit iseq kw splat: instructions +0.2% with A/A 0.00% (base 1,833 / 1,833, candidate 1,836), JIT-flat in 6 windows
- zjit cfunc: instructions +0.0% with A/A 0.00% (base 932 / 932, candidate 932), JIT-flat in 6 windows: inside the A/A, no claim
- zjit cfunc splat: instructions +0.2% with A/A 0.00% (base 2,716 / 2,716, candidate 2,722), JIT-flat in 6 windows
- zjit cfunc kw splat: instructions +0.2% with A/A 0.00% (base 1,601 / 1,601, candidate 1,604), JIT-flat in 6 windows
- zjit bmethod block: instructions +0.0% with A/A 0.00% (base 923 / 923, candidate 923), JIT-flat in 6 windows: inside the A/A, no claim
- zjit bmethod symbol: instructions +0.1% with A/A 0.00% (base 1,696 / 1,696, candidate 1,697), JIT-flat in 6 windows
- zjit attr_reader: instructions +0.0% with A/A 0.00% (base 927 / 927, candidate 927), JIT-flat in 6 windows: inside the A/A, no claim
- zjit attr_writer: instructions +0.0% with A/A 0.00% (base 927 / 927, candidate 927), JIT-flat in 6 windows: inside the A/A, no claim
- zjit Struct reader: instructions +0.0% with A/A 0.00% (base 924 / 924, candidate 924), JIT-flat in 6 windows: inside the A/A, no claim
- zjit Struct writer: instructions +0.0% with A/A 0.00% (base 927 / 927, candidate 927), JIT-flat in 6 windows: inside the A/A, no claim
- zjit attr_reader splat: instructions +0.1% with A/A 0.00% (base 1,392 / 1,392, candidate 1,393), JIT-flat in 6 windows
- zjit Struct writer splat: instructions −0.5% with A/A 0.00% (base 1,656 / 1,656, candidate 1,648), JIT-flat in 6 windows
