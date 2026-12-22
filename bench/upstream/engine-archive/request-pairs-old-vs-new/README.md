# Request pairs: old driver against an engine-free candidate

**The engine-free driver is not validated.** Before taking the lowering engine off main, an engine-free
`bench/request_pairs.rb` (layers `off_a`, `off_b` and `app_fix` only, without a `.lowrail` build or `lowrail/setup`)
was compared with the driver on main. Pair 1 was rejected and pair 2 failed the check declared before it ran, so the
engine and the current driver stay on main. The candidate is not on main; each new run below names the SHA-256 of
the driver file it ran.

## Setup, shared by every run

* App `.corpus/si-blog-ref` (real-blog-r4 with concurrent-ruby 1.3.8 from a path checkout, plus the production
  `.lowrail` build the old driver requires) and patched copy `.corpus/si-blog-fwd` (the same app with
  [the forwarding fix](../../hotline_candidates/blog-articles/concurrent-ruby-1.3.8-fwd.diff)), built as in
  [hotline_candidates](../../hotline_candidates/blog-articles/commands.sh). Route `GET:/articles`.
* Ruby 4.0.7, the 512 MiB Valgrind from `script/bench-valgrind`, interpreter, fixed-heap Callgrind, six rounds,
  `BENCH_JOBS=2`, seed 41231, on one 2-CPU orb, old run then new run.
* Command: [commands.sh](commands.sh).
* Raw samples: `samples.tar.xz` in
  [lowrail-data](https://github.com/thomasklemm/lowrail-data/blob/b71bb15032dc3cadea70e37098df7c47ac32259c/bench/upstream/engine-archive/request-pairs-old-vs-new/samples.tar.xz)
  (row in `data.tsv`), one `samples.json` per run. **Redacted:** `variant_app` held the patched copy's absolute orb
  path; it reads `.corpus/si-blog-fwd` in the archive. Nothing else was changed. Summaries, preflight results and
  per-round tables are here.

| run | driver file (`bench/request_pairs.rb`) SHA-256 | samples.json SHA-256 (redacted) |
|---|---|---|
| pair 1 old | `1513243c5a83…` (main at `60dd1cc7`) | `dfb4b61641f6…` |
| pair 1 new | `6f3dda86e516…` (candidate, seeded shuffle) | `f158efe96c45…` |
| pair 2 old | `1513243c5a83…` (main at `f0cd2f23`, unchanged since `60dd1cc7`) | `8237a6567364…` |
| pair 2 new | `6666f73d18c1…` (candidate, fixed orders) | `b26c944776cc…` |

## Pair 1 (2026-12-21): rejected

Old driver at `60dd1cc7`, the candidate as first written. The new run's A/A gate failed, so the pair does not count.

| | A/A | off_b total | off_b no_gc | app_fix total | app_fix no_gc | objects/request off_a → app_fix |
|---|---|---|---|---|---|---|
| old | pass | −0.003% [−0.075, 0.033] | −0.028% [−0.047, 0.011] | −0.057% [−0.077, 0.076] | −0.065% [−0.102, 0.054] | 2,358.36 → 2,352.56 |
| new | **fail** | −0.018% [−0.033, −0.015] | −0.021% [−0.044, −0.001] | −0.065% [−0.096, −0.021] | −0.042% [−0.092, −0.016] | 2,358.40 → 2,352.00 |

The new run’s off_b was below off_a in all six rounds for total instructions and five of six for no_gc. Both 95% intervals exclude zero but stay within ±0.5%. The app_fix medians lie inside each other’s intervals.

Per round, the new run's start order (positions 1 and 2 start together under `BENCH_JOBS=2`), from `samples.json`
start times:

| round | order | off_b total | off_b no_gc | app_fix total |
|---|---|---|---|---|
| 1 | off_a, app_fix, off_b | −0.015% | −0.002% | −0.074% |
| 2 | app_fix, off_a, off_b | −0.030% | −0.017% | −0.039% |
| 3 | app_fix, off_a, off_b | −0.017% | −0.048% | −0.106% |
| 4 | app_fix, off_b, off_a | −0.036% | −0.025% | −0.056% |
| 5 | app_fix, off_b, off_a | −0.019% | −0.040% | −0.085% |
| 6 | off_a, off_b, app_fix | −0.015% | +0.000% | −0.004% |

**Why the order changed.** Both drivers drew each round's order with a seeded shuffle of their layers (seed 41231);
that was the original order. With three layers it left the positions unbalanced: app_fix started first in four
rounds and off_b ran after off_a in four. A position or neighbour effect could then read as an A/A offset. That was
only a hypothesis: rounds 4 and 5, where off_b ran before off_a, show the same sign, and one run cannot separate a
position effect from chance. For pair 2 the candidate ran the six permutations of the three layers in a fixed order,
one per round, so each layer ran in each position, after each other layer and beside it equally often, and each
phase-order parity got one full cycle; it refused fixed-heap round counts that are not a multiple of six. The A/A
gate was unchanged: both instruction metrics within ±0.5% with zero inside the 95% interval.

## Pair 2 (2026-12-22): plan, written before the runs

* Same app, patched copy, Ruby pin, Valgrind, six rounds and settings as above; one old run (the driver at the tag
  `engine-archive-2026-12-21`) and one new run (the balanced driver). No reruns, whatever the result. (No tag was
  made: the old run used main at `f0cd2f23`, the commit it would have named.)
* **Pass** means all of:
  1. both runs' A/A gates pass;
  2. each run's app_fix median lies inside the other run's 95% interval, for total and no-GC instructions;
  3. objects per request agree as closely as in pair 1: off_a within 0.04 and app_fix within 0.56 of each other.
* If any part fails, the engine stays on main and nothing from its removal is committed.

## Pair 2: result

**Failed** (criteria 2 and 3), so the engine and the current driver stay on main. No third pair was run.

| | A/A | off_b total | off_b no_gc | app_fix total | app_fix no_gc | objects/request off_a → app_fix |
|---|---|---|---|---|---|---|
| old (main at `f0cd2f23`) | pass | −0.007% [−0.035, 0.004] | 0.000% [−0.017, 0.022] | −0.046% [−0.070, −0.017] | −0.026% [−0.057, −0.010] | 2,358.11 → 2,351.69 |
| new (candidate, fixed orders) | pass | +0.026% [−0.031, 0.065] | +0.004% [−0.034, 0.063] | +0.022% [−0.060, 0.049] | +0.015% [−0.071, 0.046] | 2,357.85 → 2,352.23 |

1. Both A/A gates pass.
2. The old app_fix medians lie inside the new intervals; the new medians (+0.022%, +0.015%) lie outside the old
   intervals. Fails.
3. off_a objects differ by 0.26 (allowed 0.04); app_fix objects by 0.54 (allowed 0.56). Fails on off_a.

Per round of the new run, in its declared order (positions 1 and 2 start together):

| round | declared order | off_b total | off_b no_gc | app_fix total | app_fix no_gc | off_a total Ir |
|---|---|---|---|---|---|---|
| 1 | off_a, off_b, app_fix | +0.067% | +0.008% | +0.040% | −0.007% | 9,077,969 |
| 2 | off_a, app_fix, off_b | +0.064% | +0.077% | +0.057% | +0.052% | 9,076,520 |
| 3 | off_b, app_fix, off_a | −0.005% | −0.000% | +0.032% | +0.040% | 9,079,425 |
| 4 | app_fix, off_b, off_a | +0.052% | +0.050% | +0.013% | +0.036% | 9,078,865 |
| 5 | app_fix, off_a, off_b | +0.000% | −0.007% | −0.046% | −0.060% | 9,082,424 |
| 6 | off_b, off_a, app_fix | −0.058% | −0.061% | −0.074% | −0.082% | 9,086,780 |

The new run's off_a moved by 0.11% across rounds (9,076,520 to 9,086,780), more than the fix's effect and four times
the old run's spread (9,081,794 to 9,084,210, 0.027%). Both deltas use off_a as their denominator. In round 3, off_b total was −0.005% and app_fix total was +0.032%. The cause of the variation is unknown; one run cannot separate driver, order and chance. [pair2-rounds.txt](pair2-rounds.txt) lists start orders, deltas and objects per request; [pair1-orders.txt](pair1-orders.txt) lists start orders and selected deltas.
