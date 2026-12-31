# RUBY19681 measured on its current head (2026-12-30)

The live PR body's numbers come from older code. This run compares PR head `f57a4da53f` with its merge base on
ruby/ruby master, `ff05ee2418`; the two trees differ only in `zjit/src/backend/lir.rs`.

**Result.** The method with 2,000 calls compiles in 77 ms instead of 472 ms. On lobsters the backend part of
compilation (`compile_lir_time`) is 4.6% shorter; its total compile time is within the noise. Shipit and railsbench
show no compile-time change outside the noise, and no benchmark runs measurably faster or slower. In instructions,
which the machine's noise doesn't reach, compilation shrinks by 8.5% on lobsters and 3.4% on shipit.
The body's lobsters and shipit `compile_time_ns` gains and its 957 to 457 ms are not what the current head gives here.

## Time

Medians. `aa` is a second, separate build of the merge base. Change and A/A follow the `--wall` rule of
[body-numbers](../../../../docs/upstream/body-numbers.md): medians of per-round ratios with 95% bootstrap intervals
over whole rounds; a change counts when the A/A interval contains 0 and its own doesn't.

| | master | aa | head | A/A | head against master and aa | verdict |
|---|---:|---:|---:|---:|---:|---|
| lobsters `compile_time` | 4,732 ms | 4,772 ms | 4,629 ms | +0.5% [−1.2, +4.0] | −1.8% [−5.5, +0.2] | within noise |
| lobsters `compile_lir_time` | 2,328 ms | 2,346 ms | 2,200 ms | +0.6% [−2.2, +3.9] | −4.6% [−7.4, −2.8] | **faster** |
| lobsters iteration | 614.7 ms | 611.0 ms | 608.7 ms | −0.3% [−2.0, +4.7] | +0.5% [−4.2, +3.1] | within noise |
| shipit `compile_time` | 3,533 ms | 3,551 ms | 3,589 ms | −0.2% [−3.2, +4.2] | +0.8% [−1.0, +3.0] | within noise |
| shipit `compile_lir_time` | 1,816 ms | 1,780 ms | 1,796 ms | −2.5% [−6.1, +1.7] | −1.5% [−3.3, +0.6] | within noise |
| shipit iteration | 1,050 ms | 1,078 ms | 1,068 ms | +1.6% [−2.0, +9.0] | +2.0% [−3.1, +4.2] | within noise |
| railsbench `compile_time` | 1,304 ms | 1,219 ms | 1,278 ms | −5.4% [−8.2, −3.2] | +2.8% [−1.2, +5.9] | no claim, the A/A itself differs |
| railsbench `compile_lir_time` | 663 ms | 649 ms | 659 ms | −1.9% [−5.3, +1.0] | +0.9% [−1.2, +3.1] | within noise |
| railsbench iteration | 1,694 ms | 1,668 ms | 1,688 ms | −1.8% [−5.0, +1.6] | +0.2% [−1.6, +3.4] | within noise |
| 2,000-call method `compile_time` | 471.8 ms | 472.7 ms | 76.9 ms | +0.9% [−4.3, +4.6] | −83.7% [−84.1, −83.0] | **faster** |
| 2,000-call method `compile_lir_time` | 449.4 ms | 450.5 ms | 57.0 ms | +0.8% [−4.3, +4.7] | −87.4% [−87.7, −87.0] | **faster** |
| 2,000-call method, one warm call | 31.9 µs | 31.9 µs | 32.3 µs | +0.4% [−2.5, +1.5] | +1.0% [−1.4, +2.7] | within noise |

Rails apps: 24 rounds. Method: 30 rounds. All planned rounds are kept and none was added after seeing results.
Single rounds are not evidence: two builds of the same commit differ by up to 24% in lobsters `compile_time` within one round.

ZJIT has no timer for register allocation alone. `compile_lir_time` is the smallest stat that contains the changed
function; it also covers lowering, the other LIR passes and emission.

## Raw output of ruby-bench

Its own table over all 24 rounds: iterations of every round together, ZJIT stats the median over rounds. ruby-bench
has no multi-round mode, so [`summary.rb`](summary.rb) builds it with ruby-bench's `ResultsTableBuilder`; the `1st itr`
columns come from round 1 only. Its p-values are for iteration time and treat iterations of one process as
independent: it marks shipit's control (`master/aa`, p 0.008) more strongly than head (p 0.025).

```
ruby-bench: 2026-12-21 ad736c2140
master: ruby 4.1.0dev (2026-12-25T17:52:08Z HEAD ff05ee2418) +ZJIT +PRISM [x86_64-linux]
aa: ruby 4.1.0dev (2026-12-25T17:52:08Z HEAD ff05ee2418) +ZJIT +PRISM [x86_64-linux]
head: ruby 4.1.0dev (2026-12-25T19:26:27Z HEAD f57a4da53f) +ZJIT +PRISM [x86_64-linux]

bench          master (ms)  compile_time_ns  compile_lir_time_ns         aa (ms)  compile_time_ns  compile_lir_time_ns       head (ms)  compile_time_ns  compile_lir_time_ns  aa 1st itr  head 1st itr   master/aa  p-value       sig  master/head  p-value       sig
lobsters     598.4 ± 11.5%    4,732,334,100        2,328,217,662   604.6 ± 10.2%    4,771,968,031        2,345,620,392   599.9 ± 12.5%    4,629,313,717        2,199,634,371       0.961         1.301       0.990    0.294                  0.997    0.809
railsbench   1680.3 ± 8.9%    1,304,292,728          663,326,799   1655.6 ± 9.1%    1,218,814,388          648,589,388   1687.3 ± 9.7%    1,277,978,665          658,809,069       0.992         0.949       1.015    0.071                  0.996    0.625
shipit      1036.0 ± 11.7%    3,533,006,985        1,816,221,342  1065.7 ± 11.6%    3,550,699,364        1,780,249,315  1059.7 ± 10.3%    3,589,139,976        1,795,573,909       1.025         0.981  0.972 (**)    0.008  p < 0.01    0.978 (*)    0.025  p < 0.05
```

The method with `--zjit-stats` (the source of 957 → 457 ms), median of 30 processes each. Its counters
make the generated code larger, so these times are longer than in the plain run above:

```diff
 method with 2,000 `s ^= o.hash` calls, --zjit --zjit-call-threshold=2 --zjit-stats
-compile_time:                                                    505ms
+compile_time:                                                    112ms
-compile_lir_time:                                                482ms
+compile_lir_time:                                                 89ms
```

(aa: 507 and 482 ms. The medians fall between two whole milliseconds and are rounded up. One round's unedited output
close to them is round 20 in `timing/method-zjit-stats.txt`: 503 and 110 ms.)

## Instructions (Callgrind)

Instructions inside ZJIT compilation, one run per build, fixed heap, 5 warmup iterations and 1 timed.

| | compile, master | head | A/A | change | `handle_caller_saved_regs`, master | head | A/A |
|---|---:|---:|---:|---:|---:|---:|---:|
| lobsters | 20,206M | 18,484M | +0.02% | −8.5% | 2,326M | 581M | +0.02% |
| shipit | 17,176M | 16,600M | −0.00% | −3.4% | 1,096M | 503M | +0.05% |
| railsbench | 6,725M | 6,812M | −2.9% | no claim | 333M | 172M | −0.00% |
| 2,000-call method | 6,750M | 406M | +0.01% | −94.0% | 6,360M | 15.7M | −0.00% |

Railsbench's total can't be used: the two master builds differ by 2.9%, mostly garbage collection that ran
inside a compile ([`callgrind-diff.txt`](callgrind-diff.txt)). The changed function's own saving there, 161M, is 2.4% of
master's compile instructions. No ISEQ failed to compile and Valgrind reported no brk overflow.

## Setup

* ruby/ruby `ff05ee24189f64bca2b08360f57ede7393e1c48d` and `f57a4da53fd2d10fb137f34e0fceadb77aa8081f`, each
  `./configure --prefix=… --enable-zjit --disable-yjit --disable-install-doc`: gcc 14.2.0 `-O3`, rustc 1.101.0
  `-C lto=thin -C opt-level=3 -C overflow-checks=on`; the generated Makefiles are the same apart from paths.
* ruby-bench `ad736c2140`, `--zjit`, default harness (15 warmup and 10 timed iterations in every process),
  `--interleave`; it pins to CPU 0 and turns address randomisation off, which is why the control is a separate
  build. The executables take all six orders in turn. Installed gems were the same for all three.
* One orb, Intel Xeon @ 2.60GHz, 4 vCPUs, 8 GB, nothing else running (load 1.0). Round 2 overlapped two short
  runs of the summary script on another core.
* [`rounds.sh`](rounds.sh), [`method.sh`](method.sh) with [`method.rb`](method.rb), [`cg.sh`](cg.sh),
  [`cg-functions.sh`](cg-functions.sh), [`cg-diff.py`](cg-diff.py); results in [`summary.txt`](summary.txt) and
  [`callgrind.txt`](callgrind.txt).
* Raw: [`rerun-2026-12-30.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/50486795cb29e43a4baa492cad083b7253f6738f/bench/upstream/ruby19681/rerun-2026-12-30.tar.xz) has the complete stdout, JSON, CSV and table of every round
  (`timing/rN.*`), every method run, the Callgrind logs and profiles, and the build configuration.

## Limits

* DECISIONS asks for an a1.xxlarge orb for timings that go into a PR body. This orb has 4 vCPUs. Thomas
  accepted these times for the PR on 2026-12-31, so they are not repeated there.
* Lobsters' total compile time may still be up to 5.5% shorter; these rounds can't tell. On shipit the interval ends
  at −1.0%, so the 3.4% fewer instructions didn't show up as time.
* The old and new figures come from different masters, machines and ruby-bench versions, so the difference
  between them has no measured cause. x86-64 only.
