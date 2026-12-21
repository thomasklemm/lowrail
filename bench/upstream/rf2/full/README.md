# RF2 full run: L, H2 and U against main (2026-12-01, a1.xxlarge)

Weighs RF2 (one subscriber walk per logged structured event) request by request: the gain on logged requests
against the cost on unlogged ones. Shapes from [shapes-triage](../shapes-triage/README.md), all on Rails main
`eeab6b0037`:

* **main**: `eeab6b0037`.
* **L**: `c1424a200d` (thomasklemm/rails `thomasklemm/rf2-preview`, = main + [shape-L-c1424a200d.diff](../shape-L-c1424a200d.diff)).
* **H2**: main + [shape-H2-8721dc55a6.diff](../shape-H2-8721dc55a6.diff), committed locally as `8f0cb2938b`.
* **U** (added mid-run by the coordinator): main + [shape-U-087a3fa4de.diff](../shape-U-087a3fa4de.diff), committed
  locally as `d2c7e5d388`: L plus every non-debug structured event handler building its payload lazily. On the
  floor app U runs L's code, so it has census and job cells only.
* **S, the stack head** (the reviewed shape, added last): `3d33163260` on thomasklemm/rails `thomasklemm/rf2-preview`,
  = main + [shape-U-stack-3d33163260.diff](../shape-U-stack-3d33163260.diff) (checked identical): U with the
  reviewer's fixes; against U it changes only how the source location is resolved (`event_reporter.rb`,
  `structured_event_subscriber.rb`, +7 −14). It has the wall cohorts; its census and job numbers are U's, and its
  floor Callgrind numbers are L's (same code on the floor app).

Ruby 4.0.10 (pin) for interpreter and YJIT, Ruby master `0d399335b7` for ZJIT. Callgrind from
`script/bench-valgrind` (3.19.0, 512 MiB brk); census from `script/cpu-census` (census 8's patched Valgrind).
CPU: `Intel(R) Xeon(R) Processor @ 2.60GHz` (lscpu), 16 vCPUs.

## Reading

**Whole request, wall time (stack head S, the reviewed shape):** on ZJIT (master) a logged minimal request is
**3.6% faster** (`GET /ok`, 192.6 → 186.1 µs, [−4.4%, −2.5%]) and **2.9% faster** (`GET /items/42`, 214.5 → 207.8 µs,
[−3.8%, −1.7%]), A/A ±0.1% with intervals containing 0, all 90 processes JIT-flat. At `:fatal` it is unchanged
(+0.4% on both, intervals [−0.9%, +0.9%] and [−0.3%, +1.7%], no claim): no measurable cost on unlogged requests.
On YJIT (4.0.10) the logged requests come out −3.0% [−3.3%, −2.5%] and −2.5% [−3.1%, −1.8%] with a passing A/A, but
the cohort is not JIT-flat (see below), so it is no claim. These are minimal requests (about 190–215 µs); in a real
app the same absolute saving (about 5–7 µs per request) is a smaller share.

**Logged requests (logging as generated):** both shapes remove 3 objects and 2.4–4.4% of a minimal request's
instructions in every mode. L keeps more of the gain on 4.0.10 (interpreter −3.7% vs −3.0% on `GET /items/42`,
YJIT −3.9% vs −2.6%); on ZJIT they are level, H2 slightly ahead (−4.0% vs −3.7%).

**Unlogged requests (`:fatal`):** L costs 2 objects per request in every mode (interpreter 179 → 181); H2 none. Instructions:
interpreter +0.27% (L) and +0.46% (H2) on `GET /items/42`; YJIT L −0.6 to −0.9%, H2 +0.3%; ZJIT both lower,
L −0.7 to −0.9%, H2 −1.8%. So the unlogged cost is an interpreter cost (and H2's also a YJIT one) of under 0.5%
of a minimal request, plus L's 2 objects.

**One unconsumed `read_fragment` (fragment logging off, the default):** L 7 → 8 objects, H2 7. Interpreter
+2.6% (L) and +3.8% (H2) of ~60k instructions (about 1,600 and 2,300 instructions); YJIT L −6.8%, H2 +1.7%;
ZJIT both about −6%.

**Census (26 workloads on three real apps, interpreter):** with logging as generated each shape is below main
beyond both A/As on 8 workloads and above it on none (median −0.33% L, −0.18% H2, −0.17% U); at `:fatal` the
median is +0.03% (L), +0.10% (H2), 0.00% (U), with 6–9 workloads above beyond the A/A, all within +0.7% (and 1–4 below; U's 4 below include −0.48% on blog's
Turbo broadcast job).

**Active Job (U only does something here):** L and H2 change a job's enqueue and execute by −0.15% to +1.5%
(H2 is the costlier, +1.1–1.5% at `info` on 4.0.10). U removes 6–8% of the instructions and 6–14 objects at
`warn` (unlogged jobs) and 0.9–1.7% and 1–2 objects at `info`, in every mode.

## Floor app, Callgrind and objects per request ([table-callgrind.md](table-callgrind.md))

`script/upstream-bench --gems '' -n 200 --warmup 300`, base main twice as A/A, [run_callgrind.sh](run_callgrind.sh);
app copies from [setup.sh](setup.sh) (each Gemfile.lock `remote:` names its own tree). Δ against the mean of the two
main processes; **bold** where the tool claims it (outside the A/A). Every YJIT and ZJIT window was JIT-flat.

| Workload | Logging | Mode | main Ir | L Δ | A/A | H2 Δ | A/A | Objects main / L / H2 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| GET /ok | generated | interp | 1,176,562 | **−3.11%** | 1.75% | **−2.40%** | 1.80% | 252 / 249 / 249 |
| GET /items/42 | generated | interp | 1,257,619 | **−3.68%** | 0.00% | **−2.99%** | 0.00% | 264 / 261 / 261 |
| GET /ok | generated | yjit | 684,505 | **−4.43%** | 0.12% | **−2.67%** | 0.02% | 256 / 253 / 253 |
| GET /items/42 | generated | yjit | 712,697 | **−3.93%** | 0.04% | **−2.56%** | 0.04% | 268 / 265 / 265 |
| GET /ok | generated | zjit | 688,920 | **−3.97%** | 0.03% | **−4.31%** | 0.37% | 250 / 247 / 247 |
| GET /items/42 | generated | zjit | 734,191 | **−3.72%** | 0.13% | **−4.02%** | 0.02% | 261 / 258 / 258 |
| GET /ok | :fatal | interp | 884,816 | +1.50% | 2.16% | +1.63% | 2.07% | 179 / 181 / 179 |
| GET /items/42 | :fatal | interp | 936,331 | **+0.27%** | 0.16% | **+0.46%** | 0.09% | 183 / 185 / 183 |
| GET /ok | :fatal | yjit | 498,199 | **−0.89%** | 0.22% | **+0.32%** | 0.00% | 182 / 184 / 182 |
| GET /items/42 | :fatal | yjit | 506,880 | **−0.63%** | 0.21% | **+0.27%** | 0.06% | 186 / 188 / 186 |
| GET /ok | :fatal | zjit | 502,868 | **−0.68%** | 0.19% | **−1.80%** | 0.05% | 177 / 179 / 177 |
| GET /items/42 | :fatal | zjit | 529,800 | **−0.87%** | 0.07% | **−1.76%** | 0.20% | 180 / 182 / 180 |
| read_fragment (unconsumed) | generated | interp | 59,939 | **+2.62%** | 0.09% | **+3.79%** | 0.02% | 7 / 8 / 7 |
| read_fragment (unconsumed) | generated | yjit | 30,228 | **−6.80%** | 0.17% | **+1.66%** | 0.05% | 7 / 8 / 7 |
| read_fragment (unconsumed) | generated | zjit | 32,075 | **−6.24%** | 0.23% | **−5.88%** | 0.34% | 7 / 8 / 7 |

`GET /ok` in the interpreter is bimodal on 4.0.10 in this run: in both `:fatal` cells (and both generated cells)
one main process measured about 876k (1,175k generated) and the other about 894k (1,196k), so its A/A is about 2%
and the `:fatal` row is no claim; `GET /items/42` in the same processes has A/A ≤ 0.16% and is the interpreter row
to read. Not investigated further.

## Active Job, Callgrind and objects per call ([table-jobs.md](table-jobs.md))

[rf2_job_info.rb](../rf2_job_info.rb) and [rf2_job_warn.rb](../rf2_job_warn.rb), `--gems
activesupport,activemodel,activejob,actionpack,actionview,railties -n 500 --warmup 1000`, main against each shape,
[run_jobs.sh](run_jobs.sh).

| Case | Logger | Mode | main Ir | L Δ (A/A) | H2 Δ (A/A) | U Δ (A/A) | Objects main / L / H2 / U |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| job enqueue | info | interp | 113,747 | **−0.12%** (0.06%) | **+1.48%** (0.09%) | **−1.28%** (0.12%) | 66 / 66 / 66 / 65 |
| job execute | info | interp | 310,446 | +0.01% (0.07%) | **+1.10%** (0.17%) | **−0.94%** (0.25%) | 166 / 166 / 166 / 164 |
| job enqueue | info | yjit | 113,812 | **+0.16%** (0.09%) | **+1.35%** (0.04%) | **−1.21%** (0.01%) | 66 / 66 / 66 / 65 |
| job execute | info | yjit | 310,831 | +0.04% (0.12%) | **+1.08%** (0.05%) | **−1.16%** (0.05%) | 166 / 166 / 166 / 164 |
| job enqueue | info | zjit | 113,612 | **+0.22%** (0.08%) | **+0.66%** (0.06%) | **−1.73%** (0.08%) | 66 / 66 / 66 / 65 |
| job execute | info | zjit | 308,355 | −0.30% (0.58%) | +0.20% (0.70%) | **−1.32%** (0.03%) | 148 / 148 / 148 / 146 |
| job enqueue | warn | interp | 89,738 | **−0.15%** (0.11%) | **+0.45%** (0.16%) | **−7.76%** (0.02%) | 59 / 59 / 58 / 53 |
| job execute | warn | interp | 262,800 | −0.08% (0.18%) | **+0.15%** (0.00%) | **−6.05%** (0.03%) | 152 / 152 / 150 / 138 |
| job enqueue | warn | yjit | 90,010 | **−0.07%** (0.04%) | **+0.56%** (0.07%) | **−7.66%** (0.05%) | 59 / 59 / 58 / 53 |
| job execute | warn | yjit | 262,404 | +0.16% (0.51%) | +0.07% (0.23%) | **−6.00%** (0.04%) | 152 / 152 / 150 / 138 |
| job enqueue | warn | zjit | 88,295 | **+0.21%** (0.06%) | **+0.13%** (0.05%) | **−8.11%** (0.05%) | 59 / 59 / 58 / 53 |
| job execute | warn | zjit | 256,013 | **+0.34%** (0.08%) | **+0.35%** (0.05%) | **−6.35%** (0.02%) | 134 / 134 / 132 / 120 |

The YJIT job cells (JIT-flat, 691 ISEQs compiled) count about as many instructions as the interpreter cells; the
comparison holds within each mode, but this micro says nothing about YJIT's speed.

## Census ([run_census.sh](run_census.sh))

Ruby 4.0.10, interpreter, census-14 heap ([heap.sh](../../census14/heap.sh)), blog, redprints-cfp and
react-starter-kit set up with `script/census setup --corpus censuslog --rails rails/rails@eeab6b0037…`, each tree
with its A/A twin, one census process at a time; shapes through `--rails PATH@SHA`. Per-workload tables:
[logging as generated](table-census-generated.md), [`:fatal`](table-census-fatal.md) ([census_table.rb](census_table.rb)).
A workload counts as beyond the A/A when |Δ| exceeds both its pair's A/As (main's and the shape's) and no run had a GC.

Logging as generated:

| Shape | Workloads | Mean Δ | Median Δ | Range | Beyond A/A: lower / higher | Mean Δ objects | Median Δ objects |
| --- | ---: | ---: | ---: | --- | --- | ---: | ---: |
| L | 26 | -0.05% | -0.33% | -1.06% to +3.76% | 8 / 0 | -0.9 | -1.7 |
| H2 | 26 | -0.03% | -0.18% | -1.91% to +2.30% | 8 / 0 | +2.0 | -3.0 |
| U | 26 | +0.05% | -0.17% | -1.97% to +3.73% | 8 / 0 | +2.0 | -2.5 |

`:fatal` (census default):

| Shape | Workloads | Mean Δ | Median Δ | Range | Beyond A/A: lower / higher | Mean Δ objects | Median Δ objects |
| --- | ---: | ---: | ---: | --- | --- | ---: | ---: |
| L | 26 | +0.07% | +0.03% | -0.24% to +1.23% | 2 / 6 | +2.6 | +2.0 |
| H2 | 26 | +0.08% | +0.10% | -2.55% to +1.22% | 1 / 9 | +17.0 | +0.1 |
| U | 26 | -0.10% | +0.00% | -2.70% to +0.29% | 4 / 6 | +19.5 | +0.4 |

Caveats:

* With logging as generated the shapes' own A/A pairs are wide (second label lower by about 1%, up to 3.8% on
  blog `PATCH article`) while main's stay under 0.4% outside the mailers; the beyond-A/A rule takes the larger A/A,
  so the 8 counted workloads come mostly from redprints-cfp, whose pairs are tight. The mean is pulled by those
  wide rows (react-starter-kit `GET home` +3.8% for L with an 8% A/A), so the median is the better summary.
* Objects of blog `perform Turbo::Streams::ActionBroadcastJob` vary by hundreds between twin runs (main at `:fatal`
  849 / 710), which drives the mean Δ objects; the median Δ objects is the one to read.
* Order: main, L, H2 at generated, then at `:fatal`; U-gen and U-fat ran last (U was added mid-run).

## ZJIT wall cohort ([run_wall.sh](run_wall.sh))

`script/upstream-bench --gems '' --modes '' --wall 30 --wall-mode zjit --warmup 1000 --core 2` on master, floor
app, base main against the stack head S, logging as generated and at `:fatal`; then `--wall-mode yjit` on 4.0.10,
logging as generated. One cohort at a time with nothing else running. Change = median of the rounds' candidate/base ratios, 95% bootstrap intervals over rounds; a change
counts only with an A/A interval containing 0 and a change interval excluding 0.

| Shape | Ruby, mode | Logging | Request | main | shape | Change [95%] | A/A [95%] | Claim | JIT-flat |
| --- | --- | --- | --- | ---: | ---: | --- | --- | --- | --- |
| S | master 0d399335b7, ZJIT | :fatal | GET /ok | 123.94 µs | 123.75 µs | +0.4% [−0.9%, +0.9%] | −0.0% [−1.1%, +1.4%] | no claim | yes |
| S | master 0d399335b7, ZJIT | :fatal | GET /items/42 | 136.63 µs | 137.11 µs | +0.4% [−0.3%, +1.7%] | +0.2% [−1.5%, +1.8%] | no claim | yes |
| S | 4.0.10, YJIT | generated | GET /ok | 193.67 µs | 188.18 µs | −3.0% [−3.3%, −2.5%] | +0.4% [−0.3%, +1.0%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /items/42 | 204.68 µs | 199.97 µs | −2.5% [−3.1%, −1.8%] | +0.5% [−0.6%, +0.7%] | no claim | no |
| S | master 0d399335b7, ZJIT | generated | GET /ok | 192.62 µs | 186.12 µs | −3.6% [−4.4%, −2.5%] | −0.1% [−0.8%, +0.9%] | faster | yes |
| S | master 0d399335b7, ZJIT | generated | GET /items/42 | 214.53 µs | 207.83 µs | −2.9% [−3.8%, −1.7%] | −0.1% [−0.7%, +0.3%] | faster | yes |

The YJIT cohort failed the JIT-flat gate: one YJIT block compiled inside a timed window in 13 of 90 processes
(`GET /ok`) and 12 (`GET /items/42`), on base, base₂ and candidate alike (`compiled_block_count` +1 each), so by the
rule it is no claim although both intervals exclude 0 and the A/A passes. A rerun with a longer warm-up
(`--warmup 3000`) would likely make it flat; not run here.

The YJIT cohort was rerun with `--warmup 3000`, logging as generated and at `:fatal`
([wall-yjit-w3000](wall-yjit-w3000/README.md)): generated −3.5% and −3.2%, `:fatal` −0.4% and −0.6% with intervals
containing 0, and again not JIT-flat (a block compiles in a timed window in 14–21 of 90 processes on both sides), so
no claim.

## Not done, or done differently

* **U on the floor app**: not run (same code as L there, per the coordinator).
* **Wall cohorts for L and H2**: replaced by the stack head's (coordinator). An L cohort (logging as generated) was
  stopped after 12 of 90 processes when the stack head took priority, and is not reported; its partial raw data is
  in the wall archive (`L-floor-gen-stopped`). L runs the same code as S on the floor app, so S's cohort stands for
  it. H2's ZJIT cohort was to run only if S's `:fatal` cohort showed a loss outside its A/A: it showed none (both intervals contain 0), so H2 was skipped.
* **Census and job cells for S**: not run; U's stand in (S differs from U only in source-location resolution).
* **Census A/A ordering**: each tree's two labels ran back to back, not interleaved.

## Raw data

[raw-callgrind.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/full/raw-callgrind.tar.xz) (every upstream-bench run directory: `results.json`, `commands.sh`,
`raw/` with each process's output and Callgrind dump, Gemfiles, `valgrind.json`), [raw-jobs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/full/raw-jobs.tar.xz),
[raw-census.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/full/raw-census.tar.xz) (the 16 census labels), [raw-wall.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/full/raw-wall.tar.xz).
