# PCC1 on ruby-bench: Callgrind Ir and wall time, with A/A (2026-12-01)

Does PCC1 (keep the fast path of protected calls in their call cache; thomasklemm/ruby
`thomasklemm/protected-call-cache` [`a3a8cd32b5`](https://github.com/thomasklemm/ruby/commit/a3a8cd32b5625c5a4bdf867e6dd222ef95adfb0a))
move a ruby-bench benchmark? Record for [PCC1](../../pr-queue/items/PCC1.md) and
[docs/upstream/protected-calls-2026-12-01.md](../../../../docs/upstream/protected-calls-2026-12-01.md). Nothing posted
upstream.

**Result.** No benchmark moves in wall time: every gated wall cell is inside its A/A (intervals ±1.5–7%), and the
three ungated cells that exclude 0 are slower, in YJIT (which PCC1 doesn't touch) and in rubocop ZJIT (Ir flat), so
they are this method's noise. Callgrind resolves PCC1: −0.10% to −0.27% Ir per iteration without a JIT (railsbench,
lobsters, shipit, liquid-c) and −0.19% to −0.28% under ZJIT (railsbench, liquid-render, liquid-c), outside the Ir
A/A, matching protected sends per iteration × the per-call saving. YJIT, the control, doesn't move. An effect of
0.1–0.3% is an order of magnitude below what ruby-bench's wall time resolves on this orb (about ±3%).

## Pins and setup

* Ruby master [`fb69fe293b`](https://github.com/ruby/ruby/commit/fb69fe293b0aeba0dc8f86a5b2ceb153ac4e5173) (`base`,
  PCC1's parent) and PCC1 `a3a8cd32b5` (`pcc1`), the same release build ([build.sh](build.sh):
  `--enable-zjit --enable-yjit --disable-install-doc optflags=-O3`, base Ruby 4.0.9), each with its own gem directory
  ([install.sh](install.sh); bundler 4.0.12 and 4.0.16 reinstalled from rubygems.org, since the build's bundled 4.0.12
  lacked `exe/`).
* ruby-bench [`43d41e22d7`](https://github.com/ruby/ruby-bench/commit/43d41e22d7fa42e15d07b44e8c78c44960a3feac)
  (2026-11-25), each benchmark's own Gemfile.lock (Rails 8.1.4.1 where it uses Rails).
* a1.xxlarge orb, `Intel(R) Xeon(R) Processor @ 2.60GHz`, 8 cores / 16 threads, one socket.
* Harness [pcc_harness.rb](pcc_harness.rb) (installed as ruby-bench's `harness/pcc.rb`; [run1.sh](run1.sh) runs one
  process in a private copy of ruby-bench, since the apps write databases and logs). `RUBY_GC_HEAP_INIT_BYTES=32 MiB`.

## 1. Which headline benchmarks make protected sends

[count.sh](count.sh) on master plus [count-fb69fe293b.patch](count-fb69fe293b.patch) (the study's `count.patch`,
rebased for `CFP_ISEQ`), interpreter, 3 warm-up then 3 counted iterations, all 16 headline benchmarks
([data/count/table.txt](data/count/table.txt), raw JSON per benchmark):

| benchmark | protected sends per iteration | main callees |
| --- | ---: | --- |
| railsbench | 54,836 | `OrderedOptions#_get` 41,805, `UrlFor#optimize_routes_generation?` 9,057, `Gem::Version#sort_key` 3,974 |
| shipit | 30,469 | `WhereClause#predicates` 24,086, `_get` 5,190, `PredicateBuilder#table=` 881 |
| lobsters | 16,803 | `_get` 9,543, `predicates` 2,368, `optimize_routes_generation?` 2,134, `IPAddr#begin_addr` 1,824 |
| rubocop | 5,365 | `Descendence#visit_descendants` 2,592, `Node#parent=` 2,122 |
| liquid-render, liquid-c | 4,700 | `Liquid::Condition#child_relation` |
| activerecord | 10 | |
| ruby-lsp | 6 | |
| chunky-png, erubi-rails, hexapdf, liquid-compile, liquid-il, mail, psych-load, sequel | 0 | |

0 denied. The six benchmarks above 1,000 sends per iteration are measured below. Expected saving without a JIT
([predict.rb](predict.rb), sends × PCC1's per-call saving for one caller class by method kind,
[data/count/predict.txt](data/count/predict.txt)): railsbench 10.1 M Ir/itr, shipit 6.1 M, lobsters 3.2 M, rubocop
1.2 M, liquid-* 1.0 M.

## 2. Callgrind Ir per iteration

[cg.sh](cg.sh): pinned Valgrind 3.19 with the 512 MiB brk reservation (`script/bench-valgrind`; no run had a brk
overflow, checked by run1.sh), `--instr-atstart=no`, collection switched on by `bench/callgrind.c` after the warm-up
(20 iterations for railsbench, shipit and lobsters, then 3 collected; 30 then 20 for the others), with GC segments
excluded. Five base and five PCC1 processes per cell (arms a–e). Delta = mean PCC1 / mean base − 1 with a 95% Welch
interval; A/A = (max − min) / mean of the five base (and of the five PCC1) processes. [summary.rb](summary.rb) `cg`,
[data/cg/table.md](data/cg/table.md), raw dumps in [data/cg-dumps.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/ruby-bench/data/cg-dumps.tar.xz), each dump's total in
[data/cg/totals.tsv](data/cg/totals.tsv) (summary.rb reads it).

| benchmark | mode | n | base Ir/itr | PCC1 Ir/itr | delta [95%] | A/A: base range | PCC1 range |
| --- | --- | --- | ---: | ---: | --- | ---: | ---: |
| railsbench | interp | 5+5 | 7.349e+09 | 7.338e+09 | -0.155% [-0.238%, -0.072%] | 0.078% | 0.147% |
| railsbench | zjit | 5+5 | 4.826e+09 | 4.816e+09 | -0.195% [-0.269%, -0.121%] | 0.090% | 0.117% |
| railsbench | yjit | 5+5 | 4.687e+09 | 4.691e+09 | +0.069% [-0.045%, +0.183%] | 0.105% | 0.201% |
| lobsters | interp | 5+5 | 3.57e+09 | 3.567e+09 | -0.095% [-0.132%, -0.058%] | 0.069% | 0.032% |
| lobsters | zjit | 5+4 | 2.454e+09 | 2.45e+09 | -0.196% [-0.351%, -0.041%] | 0.207% | 0.141% |
| lobsters | yjit | 5+5 | 2.283e+09 | 2.283e+09 | +0.012% [-0.089%, +0.112%] | 0.141% | 0.140% |
| shipit | interp | 5+5 | 5.962e+09 | 5.953e+09 | -0.146% [-0.198%, -0.093%] | 0.075% | 0.080% |
| shipit | zjit | 5+5 | 3.573e+09 | 3.569e+09 | -0.119% [-0.372%, +0.133%] | 0.377% | 0.362% |
| shipit | yjit | 5+5 | 3.129e+09 | 3.13e+09 | +0.006% [-0.207%, +0.220%] | 0.168% | 0.374% |
| rubocop | interp | 5+5 | 9.999e+08 | 9.999e+08 | +0.002% [-0.137%, +0.142%] | 0.141% | 0.195% |
| rubocop | zjit | 5+5 | 6.729e+08 | 6.722e+08 | -0.103% [-0.317%, +0.111%] | 0.230% | 0.304% |
| rubocop | yjit | 5+5 | 5.419e+08 | 5.419e+08 | +0.003% [-0.218%, +0.224%] | 0.352% | 0.263% |
| liquid-render | interp | 5+5 | 1.009e+09 | 1.009e+09 | -0.017% [-0.162%, +0.128%] | 0.179% | 0.195% |
| liquid-render | zjit | 5+5 | 5.375e+08 | 5.364e+08 | -0.191% [-0.330%, -0.053%] | 0.154% | 0.203% |
| liquid-render | yjit | 5+5 | 3.959e+08 | 3.958e+08 | -0.031% [-0.673%, +0.611%] | 0.852% | 0.958% |
| liquid-c | interp | 5+5 | 3.607e+08 | 3.597e+08 | -0.274% [-0.433%, -0.115%] | 0.249% | 0.184% |
| liquid-c | zjit | 5+5 | 3.01e+08 | 3.002e+08 | -0.283% [-0.402%, -0.164%] | 0.128% | 0.200% |
| liquid-c | yjit | 5+5 | 2.799e+08 | 2.802e+08 | +0.104% [-0.012%, +0.221%] | 0.174% | 0.123% |

Saved Ir per iteration against protected sends per iteration ([saving.rb](saving.rb),
[data/cg/saving.txt](data/cg/saving.txt)): without a JIT railsbench 11.4 M ± 6.1 M (predicted 10.1 M, 207 Ir per
send), lobsters 3.4 M ± 1.3 M (3.2 M), shipit 8.7 M ± 3.1 M (6.1 M), liquid-c 1.0 M ± 0.6 M (1.0 M); rubocop
(−0.0 M ± 1.4 M, predicted 1.2 M) and liquid-render (0.2 M ± 1.5 M, predicted 1.0 M) stay inside their noise. Under
ZJIT railsbench 9.4 M, lobsters 4.8 M, liquid-render 1.0 M, liquid-c 0.9 M (140–290 Ir per send). YJIT −3.3 M to
+0.1 M, all intervals across 0.

**Reading.** Outside A/A (interval excludes 0 and the delta exceeds both A/A ranges): no JIT railsbench −0.16%,
lobsters −0.10%, shipit −0.15%, liquid-c −0.27%; ZJIT railsbench −0.20%, liquid-render −0.19%, liquid-c −0.28%
(lobsters ZJIT −0.20% excludes 0 but its base A/A range is 0.21%). Inside A/A: rubocop and liquid-render without a
JIT, shipit and rubocop under ZJIT, every YJIT cell.

* One lobsters ZJIT PCC1 process (`pcc1-c`) crashed Valgrind 3.19's x86 decoder (`disInstr_AMD64`, SIGSEGV). The
  same failure occurred earlier with Hackatime under ZJIT. It is kept as `crashed-vg319-pcc1-c.*`, and that cell has
  4 PCC1 processes.
* ZJIT windows compile a few ISEQs each (railsbench 3–7, shipit 4–8, lobsters 18–19, rubocop 20; liquid 0), the same
  in both arms; YJIT 0–3. The A/A includes them.
* A first cohort with GC included ([data/pilot-gc-included/](data/pilot-gc-included), railsbench only, warm-up 10) had A/As of 0.3–1% from 3 vs 4 GCs per window; it
  is rejected and kept for the record. An attempt before it under system Valgrind 3.24 hit a brk segment overflow
  and was stopped and discarded.

## 3. Wall time

[wall.sh](wall.sh) (and [wall_more.sh](wall_more.sh), extra rounds for the short lanes while the long ones were still
running): one lane per benchmark, each pinned to one hyperthread of its own physical core (CPUs 2, 4, 6, 8, 10, 12;
siblings idle), serial within the lane; per round and mode three fresh processes base-a, pcc1, base-b in an order
rotated by round. GC on. Warm-up: interpreter 10 iterations; ZJIT and YJIT 35 (railsbench, liquid-*) or 60 (shipit,
lobsters, rubocop) from a 60-iteration ZJIT probe ([data/zjit-warm-probe/](data/zjit-warm-probe)); then 10
(railsbench, shipit), 15 (lobsters) or 50 timed iterations. A process's value is the median of its timed
iterations. Delta = PCC1 / base-a − 1 and A/A = base-b / base-a − 1 per round, mean over rounds with a 95% t-interval.
**JIT-flat gate** as `script/census --wall`: a JIT process passes when its counters (ZJIT compiled ISEQs, side exits
and invalidation time; YJIT compiled ISEQs, blocks and invalidations) don't move over its last six warm-up iterations
and its timed ones; a round counts only when all three processes pass. [summary.rb](summary.rb) `wall`,
[data/wall/table.md](data/wall/table.md), raw JSON per process in data/wall/.

Interpreter and YJIT from the first cohort ([data/wall/table.md](data/wall/table.md)); ZJIT from the rerun with longer
warm-ups ([wall-zjit2.sh](wall-zjit2.sh), [data/wall-zjit2/table.md](data/wall-zjit2/table.md)), because in the first
cohort every ZJIT process compiled 2 ISEQs around warm-up iterations 29–30 and so failed the census gate. Gate:
`census` = every process of every used round passed; `none` = counters moved inside timed iterations in every round
(YJIT keeps compiling a few blocks; rubocop under ZJIT compiles at timed iteration 11 even after 120 warm-up), so all
rounds are used and the cell is not gated.

| benchmark | mode | gate | rounds | base ms | PCC1 ms | delta [95%] | A/A base [95%] |
| --- | --- | --- | --- | ---: | ---: | --- | --- |
| railsbench | interp | - | 6 | 2806.4 | 2818.7 | +0.44% [−1.62%, +2.50%] | −0.05% [−2.28%, +2.17%] |
| railsbench | zjit | census | 6 | 1583.4 | 1577.3 | −0.37% [−2.09%, +1.35%] | −0.81% [−3.24%, +1.62%] |
| railsbench | yjit | timed only | 6 | 1567.1 | 1569.2 | +0.19% [−2.38%, +2.75%] | +0.29% [−2.92%, +3.49%] |
| lobsters | interp | - | 6 | 1195.2 | 1224.4 | +2.65% [−4.36%, +9.67%] | +0.91% [−5.17%, +6.99%] |
| lobsters | zjit | census | 2 of 6 | 646.0 | 644.5 | −0.22% [−4.02%, +3.58%] | +3.96% [−57.1%, +65.0%] |
| lobsters | yjit | none | 6 | 699.0 | 718.6 | +2.90% [−0.79%, +6.59%] | +1.16% [−4.79%, +7.11%] |
| shipit | interp | - | 6 | 2067.8 | 2102.9 | +1.70% [−2.06%, +5.45%] | −0.75% [−4.76%, +3.26%] |
| shipit | zjit | census | 6 | 1198.8 | 1199.9 | +0.09% [−1.53%, +1.71%] | −0.71% [−2.18%, +0.76%] |
| shipit | yjit | none | 6 | 1044.5 | 1080.6 | +3.44% [+0.66%, +6.22%] | −0.71% [−3.46%, +2.03%] |
| rubocop | interp | - | 12 | 191.8 | 195.2 | +1.85% [−0.76%, +4.45%] | −1.16% [−2.99%, +0.67%] |
| rubocop | zjit | none | 20 | 116.0 | 119.1 | +2.83% [+0.25%, +5.41%] | +0.51% [−1.97%, +2.99%] |
| rubocop | yjit | none | 12 | 107.1 | 109.1 | +1.91% [−0.84%, +4.65%] | +1.89% [−0.75%, +4.53%] |
| liquid-render | interp | - | 20 | 169.2 | 170.0 | +0.51% [−0.56%, +1.57%] | +0.70% [−0.84%, +2.23%] |
| liquid-render | zjit | census | 20 | 88.8 | 89.4 | +0.68% [−1.48%, +2.84%] | −0.88% [−3.17%, +1.41%] |
| liquid-render | yjit | none | 20 | 64.0 | 66.0 | +3.34% [+0.63%, +6.04%] | +2.17% [+0.39%, +3.95%] |
| liquid-c | interp | - | 30 | 72.9 | 73.2 | +0.36% [−0.92%, +1.65%] | +1.34% [+0.20%, +2.47%] |
| liquid-c | zjit | census | 20 | 53.6 | 52.9 | −1.19% [−3.91%, +1.54%] | −0.33% [−2.71%, +2.05%] |
| liquid-c | yjit | none | 30 | 50.5 | 51.2 | +1.70% [−0.47%, +3.88%] | +1.59% [−0.38%, +3.56%] |

**Reading.** Every gated cell (interpreter, ZJIT `census`) has an interval that contains 0 and overlaps its A/A.
Three ungated cells exclude 0 in the slower direction: shipit YJIT +3.4%, liquid-render YJIT +3.3% and rubocop ZJIT
+2.8%. None of them is an effect of PCC1: YJIT never takes PCC1's path (Ir unchanged, section 2), rubocop's Ir under
ZJIT is −0.10% [−0.32%, +0.11%], liquid-render YJIT's own A/A excludes 0 too, and each of these cells has
JIT compiles inside its timed iterations. They show what this wall method resolves on this orb: about ±3%. The
Ir savings (0.1–0.3%) are an order of magnitude below that, and the slower interpreter point estimates (+0.4% to
+2.7%, all inside A/A) run against the Ir direction. Wall time doesn't show PCC1.
