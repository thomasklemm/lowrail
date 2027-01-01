Objects and Callgrind instructions per call, base and candidate Ruby, no JIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `URI.parse` | 17 | 17 | 51,071 | 51,039 | within noise |
| `lead(*x, 4)` | 1 | 1 | 2,746 | 2,745 | −0.0% |
| `lead_kw(*x, 4)` | 1 | 1 | 2,917 | 2,916 | −0.0% |
| `exact(*x, 4)` | 1 | 1 | 2,663 | 2,662 | −0.0% |
| `unused rest` | 1 | 1 | 2,752 | 2,751 | −0.0% |
| `20 elements` | 1 | 1 | 2,343 | 2,343 | within noise |
| `control: lead(*x)` | 1 | 1 | 2,137 | 2,137 | within noise |

Objects and Callgrind instructions per call, base and candidate Ruby, ZJIT

| | Objects, master | Objects, branch | Instructions, master | Instructions, branch | Change |
| --- | ---: | ---: | ---: | ---: | ---: |
| `URI.parse` | 18 | 17 | 36,126 | 36,026 | within noise |
| `lead(*x, 4)` | 2 | 1 | 1,844 | 1,867 | +1.3% |
| `lead_kw(*x, 4)` | 2 | 1 | 1,860 | 1,868 | within noise |
| `exact(*x, 4)` | 2 | 1 | 1,861 | 1,787 | −4.0% |
| `unused rest` | 1 | 1 | 1,798 | 1,877 | +4.4% |
| `20 elements` | 2 | 1 | 1,655 | 1,491 | −9.9% |
| `control: lead(*x)` | 1 | 1 | 1,095 | 1,095 | within noise |

Record (not for the body): Callgrind and benchmark-ips cells take base = mean of two base runs, A/A = their spread. Raw output and commands in /home/user/workspace/repo/bench/upstream/zsr1/body-ir.
- JIT-flat: compiled_iseq_count, failed_iseq_count, compiled_side_exit_count, invalidation_count unchanged in every measured window (each Callgrind N and N = 0 run; each benchmark-ips report from `running` to its last timed interval; every timed wall window)
- base: ruby 4.2.0dev (2027-01-01T21:50:47Z master e46233df27) +PRISM [x86_64-linux]
- candidate: ruby 4.2.0dev (2027-01-01T21:50:47Z thomasklemm/zjit-s.. e46233df27) +PRISM [x86_64-linux]
- interp URI.parse: instructions −0.1% with A/A 0.13% (base 51,039 / 51,103, candidate 51,039): inside the A/A, no claim
- interp lead(*x, 4): instructions −0.0% with A/A 0.00% (base 2,746 / 2,746, candidate 2,745)
- interp lead_kw(*x, 4): instructions −0.0% with A/A 0.00% (base 2,917 / 2,917, candidate 2,916)
- interp exact(*x, 4): instructions −0.0% with A/A 0.00% (base 2,663 / 2,663, candidate 2,662)
- interp unused rest: instructions −0.0% with A/A 0.00% (base 2,752 / 2,752, candidate 2,751)
- interp 20 elements: instructions +0.0% with A/A 0.00% (base 2,343 / 2,343, candidate 2,343): inside the A/A, no claim
- interp control: lead(*x): instructions +0.0% with A/A 0.00% (base 2,137 / 2,137, candidate 2,137): inside the A/A, no claim
- zjit URI.parse: instructions −0.3% with A/A 0.62% (base 36,014 / 36,237, candidate 36,026), JIT-flat in 6 windows: inside the A/A, no claim
- zjit lead(*x, 4): instructions +1.3% with A/A 0.03% (base 1,843 / 1,844, candidate 1,867), JIT-flat in 6 windows
- zjit lead_kw(*x, 4): instructions +0.4% with A/A 1.72% (base 1,876 / 1,844, candidate 1,868), JIT-flat in 6 windows: inside the A/A, no claim
- zjit exact(*x, 4): instructions −4.0% with A/A 0.00% (base 1,861 / 1,861, candidate 1,787), JIT-flat in 6 windows
- zjit unused rest: instructions +4.4% with A/A 0.03% (base 1,797 / 1,798, candidate 1,877), JIT-flat in 6 windows
- zjit 20 elements: instructions −9.9% with A/A 0.00% (base 1,655 / 1,655, candidate 1,491), JIT-flat in 6 windows
- zjit control: lead(*x): instructions +0.0% with A/A 0.00% (base 1,095 / 1,095, candidate 1,095), JIT-flat in 6 windows: inside the A/A, no claim
