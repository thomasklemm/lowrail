Objects and Callgrind instructions per call, base and candidate Ruby, no JIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `iseq simple` | 0 | 0 | 1,130 | 1,130 | within noise |
| `iseq optional` | 0 | 0 | 1,214 | 1,214 | within noise |
| `iseq keyword` | 0 | 0 | 1,415 | 1,415 | within noise |
| `iseq splat` | 0 | 0 | 1,432 | 1,435 | +0.2% |
| `iseq kw splat` | 0 | 0 | 1,799 | 1,801 | within noise |
| `cfunc` | 0 | 0 | 966 | 966 | within noise |
| `cfunc splat` | 1 | 1 | 2,690 | 2,696 | +0.2% |
| `cfunc kw splat` | 0 | 0 | 1,634 | 1,637 | +0.2% |
| `bmethod block` | 0 | 0 | 1,306 | 1,306 | within noise |
| `bmethod symbol` | 0 | 0 | 1,676 | 1,677 | +0.1% |
| `attr_reader` | 0 | 0 | 1,042 | 1,042 | within noise |
| `attr_writer` | 0 | 0 | 1,119 | 1,119 | within noise |
| `Struct reader` | 0 | 0 | 999 | 999 | within noise |
| `Struct writer` | 0 | 0 | 1,067 | 1,069 | +0.2% |
| `attr_reader splat` | 1 | 1 | 1,473 | 1,456 | −1.2% |
| `Struct writer splat` | 0 | 0 | 1,640 | 1,632 | −0.5% |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/cme1/ir-5294ac893c.
- base: ruby 4.2.0dev (2026-12-29T12:41:29Z master cb3a5a3d12) +PRISM [x86_64-linux]
- candidate: ruby 4.2.0dev (2026-12-29T14:07:11Z keep-cme-across-ar.. 5294ac893c) +PRISM [x86_64-linux]
- interp iseq simple: instructions +0.0% with A/A 0.00% (base 1,130 / 1,130, candidate 1,130): inside the A/A, no claim
- interp iseq optional: instructions +0.0% with A/A 0.00% (base 1,214 / 1,214, candidate 1,214): inside the A/A, no claim
- interp iseq keyword: instructions +0.0% with A/A 0.00% (base 1,415 / 1,415, candidate 1,415): inside the A/A, no claim
- interp iseq splat: instructions +0.2% with A/A 0.00% (base 1,432 / 1,432, candidate 1,435)
- interp iseq kw splat: instructions +0.1% with A/A 0.11% (base 1,798 / 1,800, candidate 1,801): inside the A/A, no claim
- interp cfunc: instructions +0.0% with A/A 0.00% (base 966 / 966, candidate 966): inside the A/A, no claim
- interp cfunc splat: instructions +0.2% with A/A 0.00% (base 2,690 / 2,690, candidate 2,696)
- interp cfunc kw splat: instructions +0.2% with A/A 0.00% (base 1,634 / 1,634, candidate 1,637)
- interp bmethod block: instructions +0.0% with A/A 0.00% (base 1,306 / 1,306, candidate 1,306): inside the A/A, no claim
- interp bmethod symbol: instructions +0.1% with A/A 0.00% (base 1,676 / 1,676, candidate 1,677)
- interp attr_reader: instructions +0.0% with A/A 0.00% (base 1,042 / 1,042, candidate 1,042): inside the A/A, no claim
- interp attr_writer: instructions +0.0% with A/A 0.00% (base 1,119 / 1,119, candidate 1,119): inside the A/A, no claim
- interp Struct reader: instructions +0.0% with A/A 0.00% (base 999 / 999, candidate 999): inside the A/A, no claim
- interp Struct writer: instructions +0.2% with A/A 0.00% (base 1,067 / 1,067, candidate 1,069)
- interp attr_reader splat: instructions −1.2% with A/A 0.00% (base 1,473 / 1,473, candidate 1,456)
- interp Struct writer splat: instructions −0.5% with A/A 0.00% (base 1,640 / 1,640, candidate 1,632)
