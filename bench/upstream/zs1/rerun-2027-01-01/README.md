# ZS1 measured on its current head (2027-01-01)

The live PR body's numbers compare the old head `7b03404bd7` with master `a43519979c` (2026-11-25). This run compares
the current head `f794434bae` with its merge base on ruby/ruby master, `ff05ee2418`.

**Result.** Neither shipit nor lobsters gets slower. With warm processes taking turns iteration by iteration, head's
time is −0.6% [−1.2, −0.0] on shipit, −0.5% [−1.1, −0.0] on lobsters and −0.8% [−1.2, −0.4] on railsbench. Two builds
of the same master differ by about as much, so this rules out a slowdown but is no claimable speedup. The old table's
0.962 and 0.973 were noise. Callgrind counts 0.4% to 0.6% fewer instructions per warm iteration on all three apps,
with an A/A of 0.06% or less. The two small benchmarks take about 20% less time.

## Shipit and lobsters

Medians. `aa` is a second, separate build of the merge base. Change and A/A follow the `--wall` rule of
[body-numbers](../../../../docs/upstream/body-numbers.md): medians of per-round ratios with 95% bootstrap intervals over
whole rounds; a change counts when the A/A interval contains 0 and its own doesn't. Negative is faster.

**Alternating iterations** ([`lockstep.rb`](lockstep.rb)), 30 rounds per benchmark. A round boots one process per build
on the same CPU, and the three take turns: one iteration each, in rotating order. Slow phases of the machine then hit
all three builds, which separate ruby-bench processes can't ensure.

| wall time per iteration | master | aa | head | A/A | head against master and aa |
|---|---:|---:|---:|---:|---:|
| shipit, iterations 26–61 | 1,097.6 ms | 1,092.4 ms | 1,086.2 ms | −0.5% [−1.0, +0.1] | −0.6% [−1.2, −0.0] |
| shipit, iterations 16–25 | 1,098.2 ms | 1,110.6 ms | 1,100.9 ms | +0.4% [−0.3, +1.3] | −0.7% [−1.2, +0.1] |
| lobsters, iterations 26–61 | 766.1 ms | 765.7 ms | 758.0 ms | −0.6% [−0.9, +0.2] | −0.5% [−1.1, −0.0] |
| lobsters, iterations 16–25 | 772.7 ms | 751.3 ms | 744.7 ms | +0.8% [−1.0, +1.7] | −0.8% [−1.8, +1.0] |
| railsbench, iterations 26–61 | 1,469.1 ms | 1,488.4 ms | 1,456.7 ms | +0.8% [−0.1, +1.6] | −0.8% [−1.2, −0.4] |
| railsbench, iterations 16–25 | 1,446.1 ms | 1,439.7 ms | 1,434.1 ms | −0.1% [−0.8, +0.7] | −0.8% [−1.3, −0.2] |

Iterations 16–25 are the ones ruby-bench times by default. The largest slowdown inside any interval is 1.0% (lobsters,
16–25); warm iterations leave none. Allowing for
the half percent by which two builds of the same commit differ, a real slowdown of more than about 1% is ruled out.

By the rule the warm rows count as faster. They are still not a speed claim: against `aa` alone head is −0.2% on shipit
[−1.1, −0.0] and lobsters [−0.8, +0.2]. The intervals cover rounds, not builds, and there is one build of head.

**Instructions** (Callgrind) per warm iteration, garbage collection left out, 6 iterations per build after at least 100
warmup iterations. No window compiled or invalidated anything.

| | master | aa | head | A/A | change |
|---|---:|---:|---:|---:|---:|
| shipit | 2,751.2M | 2,752.7M | 2,739.0M | +0.06% | −0.44% |
| lobsters | 1,997.6M | 1,997.6M | 1,985.2M | +0.00% | −0.62% |
| railsbench | 3,611.7M | 3,609.4M | 3,593.2M | −0.06% | −0.51% |

The savings are in `rb_vm_send`, `vm_caller_setup_arg_block` and the method lookup behind them. The new guard's
`rb_vm_get_cref` costs 0.5M to 0.9M instructions per iteration ([`callgrind.txt`](callgrind.txt)). Per call:

| | master | head | change |
|---|---:|---:|---:|
| `one(i, &:itself)`, Ruby callee | 1,086 | 690 | −396 (−36.4%) |
| `[1, 2, 3].map(&:itself)`, Ruby callee under a JIT | 3,115 | 2,695 | −420 (−13.5%) |
| `[1, 2, 3].sum(&:itself)`, C callee | 2,348 | 2,020 | −328 (−14.0%) |

The same calls with a block literal don't change (at most 0.1%).

**Warmup.** Head generates 0.7% to 1.0% more code. In the 24 ruby-bench rounds lobsters' first iteration was 2.2% slower
[+1.2, +3.4]; the alternating rounds don't confirm it (+0.5% [−2.0, +3.1]). Shipit's compile time in the first iteration
was 1.4% longer there [+0.1, +2.3]. Over the first 25 iterations together no app is slower.

## ruby-bench table

24 rounds of `run_benchmarks.rb`, each with three fresh processes per benchmark. Iterations of all rounds together;
ruby-bench has no multi-round mode, so [`summary.rb`](summary.rb) builds the table with its `ResultsTableBuilder`. The
`1st itr` columns come from round 1 only. Its p-values treat iterations of one process as independent.

```
ruby-bench: 2026-12-21 ad736c2140-dirty
master: ruby 4.1.0dev (2026-12-25T17:52:08Z HEAD ff05ee2418) +ZJIT +PRISM [x86_64-linux]
aa: ruby 4.1.0dev (2026-12-25T17:52:08Z HEAD ff05ee2418) +ZJIT +PRISM [x86_64-linux]
head: ruby 4.1.0dev (2026-12-25T19:34:20Z HEAD f794434bae) +ZJIT +PRISM [x86_64-linux]

bench           master (ms)        aa (ms)      head (ms)  aa 1st itr  head 1st itr    master/aa  p-value        sig  master/head   p-value        sig
lobsters      657.9 ± 14.4%  656.3 ± 17.9%  660.6 ± 16.1%       0.959         0.940        1.002    0.870                   0.996     0.769
railsbench    1357.2 ± 8.2%  1366.1 ± 9.8%  1358.6 ± 9.2%       1.017         1.058        0.994    0.431                   0.999     0.895
shipit        1115.4 ± 8.8%  1100.0 ± 7.8%  1105.8 ± 9.1%       1.035         0.923        1.014    0.069                   1.009     0.292
attr-read     255.4 ± 12.6%  243.6 ± 13.3%  198.4 ± 14.2%       1.049         1.264  1.049 (***)  4.7e-10  p < 0.001  1.287 (***)  1.4e-175  p < 0.001
symbol-block  372.6 ± 15.7%  361.1 ± 13.4%  294.3 ± 16.9%       1.015         1.229   1.032 (**)    0.008   p < 0.01  1.266 (***)   3.6e-64  p < 0.001
```

The same rounds with the rule above: lobsters +0.0% [−2.7, +4.1], railsbench +0.5% [−0.7, +2.0], shipit −0.3%
[−1.8, +2.4], all within the noise. Alone, this table could not have settled a 3% question.

**The two small benchmarks** have a failing control in this table: the second master build is 5% (attr-read) and 2%
(symbol-block) faster than the first. In the alternating rounds (iterations 26–61):

| | A/A | head against master | head against aa | rounds in which head is faster |
|---|---:|---:|---:|---:|
| symbol-block | +0.9% [−0.3, +1.3] | −20.6% [−21.0, −19.8] | −21.0% [−21.8, −20.3] | 30 of 30 |
| attr-read | −6.4% [−7.0, −5.2] | −24.7% [−25.6, −23.7] | −19.5% [−20.3, −18.8] | 30 of 30 |

Symbol-block is a clean claim. For attr-read the rule allows none, because its A/A excludes 0: garbage collection takes
35 ms per iteration on `master` and 24 ms on `aa`, and the ranges over 30 rounds
do not overlap. The cause was not looked for. Head is about 19% faster than the better of the two.

## ZJIT stats

25 iterations of railsbench with `--zjit-stats`: counters that move by more than 1%, 1,000 and three times the
difference between master and `aa` ([`stats_diff.rb`](../stats_diff.rb)), plus `zjit_alloc_bytes`. Two runs per build.

```diff
 calls to C functions from JIT code:
-  rb_vm_send: 3,871,367
+  rb_vm_send: 2,810,003
 most called JIT functions:
-  each@<internal:array>:266: 757,512
+  each@<internal:array>:266: 657,469
-send fallback reasons (total): 17,199,178
+send fallback reasons (total): 16,137,814
 send fallback reasons:
-  one_or_more_complex_arg_pass: 2,626,496
+  one_or_more_complex_arg_pass: 2,376,681
-  send_block_arg_not_nil: 811,605
+  send_block_arg_not_nil: 56
-dynamic_send_count: 17,199,178
+dynamic_send_count: 16,137,814
-iseq_optimized_send_count: 76,884,118
+iseq_optimized_send_count: 77,882,770
-vm_write_stack_count: 21,108,796
+vm_write_stack_count: 20,047,434
-zjit_alloc_bytes: 7,976,540
+zjit_alloc_bytes: 7,985,030
```

* All counters above except `zjit_alloc_bytes` are identical in master and `aa`. `zjit_alloc_bytes` is 7,973,715 on `aa`,
  so the 8,490 more bytes (0.11%) stand against an A/A of 2,825. Generated code grows by 73,728 bytes (1.0%, A/A 0).
* Head calls `rb_vm_get_cref` 1,061,356 times, once per specialized send. The refinements guard never exits on any app,
  and no run ran out of JIT memory.
* Lobsters loses 4.4% of its dynamic sends and shipit 5.1%. The other four benchmarks are in
  [`stats-diff.txt`](stats-diff.txt).

## What no longer held in the old body

Replaced on 2027-01-01 at 18:38 UTC with Thomas's OK, after Astra and Opus approved the new text. This list describes the body before that.

* **Every number in the table and the stats diff.** They belong to the old head and master.
* **The app rows look like slowdowns** (shipit 0.962, lobsters 0.973). Neither app is slower.
* **`send_block_arg_not_nil` 2,880,389 → 2,068,121** is now 811,605 → 56. k0kubun's `24a8528119` (ruby/ruby 20862)
  specialized the forwarded block parameters on master; what was left on railsbench is the Symbols. The saving itself is
  the same, about 42,000 dynamic sends per iteration.
* **`zjit_alloc_bytes` +13,347** is now +8,490.
* **"k0kubun's `bac34035c7` in Shopify/ruby#1030 covers that part"** is out of date: the part is on master with
  `24a8528119`.
* **"`master-again` is master a second time"** describes the same binary run twice. Here the control is a second build.

The mechanism in the first two paragraphs still matches the head's code.

## Setup

* ruby/ruby `ff05ee24189f64bca2b08360f57ede7393e1c48d` (twice) and `f794434baed68180077579bb2b932cc2f92919c1`, each
  `./configure --prefix=… --enable-zjit --disable-yjit --disable-install-doc` ([`build.sh`](build.sh)): gcc 14.2.0 `-O3`,
  rustc 1.101.0 `-C lto=thin -C opt-level=3 -C overflow-checks=on`. The generated Makefiles are the same apart from paths.
* ruby-bench `ad736c2140` with railsbench, lobsters and shipit on Rails main `8217632cf8`, the Rails of the live body's
  numbers ([`setup-bench.sh`](setup-bench.sh)). The bundled Rails 8.1.4.1 has no `cast_value(&:value!)`, so attr-read would
  measure nothing there. Installed gems were the same for all three builds.
* One a1.xxlarge orb: Intel Xeon @ 2.60GHz, 16 vCPUs, 31 GB.
* Table: `--zjit`, default harness (15 warmup and at least 10 timed iterations, and at least 10 seconds in total), `--interleave`,
  pinned to CPU 4, address randomisation off, nothing else running. The executables take all six orders in turn.
* Alternating rounds: address randomisation on; four lanes, each on its own physical core, run next to each other.
* [`rounds.sh`](rounds.sh), [`lockstep-queue.sh`](lockstep-queue.sh), [`stats.sh`](stats.sh),
  [`cg-queue.sh`](cg-queue.sh), [`cg-diff.py`](cg-diff.py), [`per-call.py`](per-call.py); all intervals in
  [`summary.txt`](summary.txt).
* Raw: [`rerun-2027-01-01.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/b1dba1731c56facf7e3b8ec9176b7f4448fc811c/bench/upstream/zs1/rerun-2027-01-01.tar.xz) has the complete stdout, JSON, CSV and table of every round, every iteration of the alternating rounds,
  the stats, the Callgrind profiles and the build configuration.

## Deviations

* **Shipit was measured twice.** The first setup left it on Rails 8.1.4.1, because a substitution hit a comment in its
  Gemfile. Counters, rounds, alternating rounds and Callgrind were all repeated on Rails main, so the table's shipit row
  comes from 24 rounds of shipit alone, run after the other four. The 8.1.4.1 rounds agree: −0.9% [−1.5, −0.4]
  alternating and −2.2% [−3.9, −0.8] in the ruby-bench rounds.
* Two symbol-block rounds overlapped the start of Callgrind and were repeated for that reason alone. Both versions are in
  the archive.
* Rounds were planned in advance (24 and 30) and none was added after seeing results.

## Limits

* One build of head. Code layout differs between builds and can shift time by about half a percent, as the A/A shows.
* Callgrind's counts leave out garbage collection and compilation. They are not time.
* x86-64 only.
