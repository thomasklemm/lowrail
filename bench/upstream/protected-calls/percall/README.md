# Per-call cost of protected sends (Callgrind micro and benchmark-driver)

a1.xxlarge orb: **Intel(R) Xeon(R) Processor @ 2.60GHz** (`lscpu`: model 106, 8 cores × 2 threads, 1 socket, KVM,
54 MiB L3). Rubies on ruby/ruby `fb69fe293b`, release builds with `--enable-yjit --enable-zjit optflags=-O3`
([build.sh](../build/build.sh)): master, proto ([proto.patch](../patches/proto.patch)), proto2 v3
([proto2.patch](../patches/proto2.patch), `a3a8cd32b5`), and h9 = k0kubun/ruby `zjit-headline9` `e87bbd8780` (its own
tree, not on fb69fe293b; the name keeps the driver working).

## Callgrind Ir per call

[jit2.sh](jit2.sh) RUBY MODE runs [micro2.rb](micro2.rb) under system Valgrind 3.24 at 20,000 and 40,000 calls per
shape and prints (Ir(40k) − Ir(20k)) / 20,000 minus the same for `s_empty`: Ir per call above an empty call of the
caller method. Default ZJIT/YJIT options. Raw: [jit2-raw.tsv](jit2-raw.tsv) (proto2 v1 and v2, superseded:
`jit2-raw-proto2-v{1,2}-superseded.tsv`; the first pass before the alt shapes: [jit-raw-v1.tsv](jit-raw-v1.tsv)).

Shapes: `iseq` a Ruby method, `ivar` an attr_reader (through an alias), `get` `Hash#[]` through an alias on a Hash
subclass (OO1's shape), each `_pub` and `_prot`; `alt` two caller classes alternating on one receiver class (`alt1`
the same class twice, the control), `alt3` three.

| mode | shape | master | proto | proto2 v3 | h9 |
| --- | --- | ---: | ---: | ---: | ---: |
| interp | iseq_pub | 166.9 | 165.2 | 167.9 | 165.7 |
| interp | iseq_prot | 459.2 | 213.0 | 231.2 | 458.1 |
| interp | ivar_pub | 111.8 | 107.6 | 112.2 | 110.0 |
| interp | ivar_prot | 379.7 | 155.8 | 172.3 | 379.6 |
| interp | get_pub | 265.2 | 261.1 | 266.7 | 264.2 |
| interp | get_prot | 500.0 | 304.0 | 330.3 | 501.4 |
| interp | alt_pub | 578.6 | 577.8 | 580.0 | 582.4 |
| interp | alt_prot | 811.7 | 877.6 | 735.6 | 814.1 |
| interp | alt3_pub | 557.5 | 554.5 | 555.1 | 555.4 |
| interp | alt3_prot | 794.3 | 858.5 | 717.3 | 789.8 |
| interp | alt1_prot | 618.4 | 432.1 | 448.1 | 619.1 |
| yjit | iseq_prot | 83.4 | 81.1 | 81.0 | 81.4 |
| yjit | ivar_prot | 86.1 | 86.8 | 85.2 | 85.9 |
| yjit | get_prot | 223.6 | 223.4 | 228.1 | 222.1 |
| yjit | alt_prot | 248.2 | 249.1 | 250.1 | 246.9 |
| yjit | alt3_prot | 286.6 | 288.3 | 291.3 | 286.1 |
| zjit | iseq_pub | 31.7 | 30.4 | 28.5 | 1.4 |
| zjit | iseq_prot | 574.9 | 327.1 | 343.0 | 23.6 |
| zjit | ivar_pub | 32.3 | 33.3 | 30.1 | 25.7 |
| zjit | ivar_prot | 451.7 | 227.4 | 243.6 | 27.9 |
| zjit | get_pub | 171.1 | 172.0 | 167.2 | 154.5 |
| zjit | get_prot | 565.9 | 373.8 | 391.5 | 157.5 |
| zjit | alt_prot | 592.6 | 658.6 | 514.8 | 197.0 |
| zjit | alt3_prot | 650.0 | 714.9 | 563.5 | 245.2 |
| zjit | alt1_prot | 588.5 | 396.2 | 417.9 | 194.9 |

(all YJIT rows in [jit2-table.md](jit2-table.md); public YJIT shapes don't move.)

* **Interpreter, protected − public:** master +292 (iseq), +268 (attr_reader), +235 (`Hash#[]`); proto +48, +48, +43;
  proto2 v3 +63, +60, +64. This orb reproduces the coordinating thread's 2-core numbers within a few Ir (master iseq 459
  vs 478 there; proto 213 vs 225).
* **proto2 v3 vs proto:** single caller class costs 16–26 Ir more per call than proto; alternating callers no longer
  lose: `alt_prot` 736 (master 812, proto 878) and `alt3_prot` 717 (master 794, proto 859). proto2 v2 (superseded)
  had `alt_prot` 745 and `alt3_prot` 874.
* **YJIT** compiles protected sends with its own guard; neither prototype moves it (±5 Ir, the run's noise).
* **ZJIT on master** falls back on protected sends through the interpreter's `vm_call_method`, so the prototypes save
  there what they save in the interpreter (575 → 327/343 for iseq). **h9** compiles them: 24–28 Ir for iseq and
  attr_reader, 158 for `Hash#[]`, about what a public send costs there; the alt shapes cost h9 nothing extra.

## Wall time: benchmark-driver

[vm_call_protected.yml](../vm_call_protected.yml), in ruby/ruby's `benchmark/` format: the micro's shapes, public and
protected, plus two caller classes alternating on one receiver class (`*_two_callers`), 30 M loops.
[bd.sh](../bd.sh) runs it pinned to CPU 2 with `--repeat-count 10 --output=markdown --output-compare -v` (as `make
benchmark` prints it): master vs proto, master vs proto2 v3 and the A/A master vs master, interpreter and `--zjit`,
on an otherwise idle orb. Raw output: [bd/](bd/).

Interpreter, M i/s (each pair its own master run; ratio = second / master):

| benchmark | A/A master / master2 | ratio | master / proto | **proto/master** | master / proto2 v3 | **proto2/master** |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| iseq_public | 47.387 / 46.688 | -1.5% | 45.328 / 41.971 | **-7.4%** | 45.624 / 43.682 | **-4.3%** |
| iseq_protected | 31.615 / 31.247 | -1.2% | 30.637 / 34.839 | **+13.7%** | 29.471 / 39.511 | **+34.1%** |
| attr_reader_public | 68.617 / 69.406 | +1.1% | 67.97 / 58.739 | **-13.6%** | 66.669 / 68.65 | **+3.0%** |
| attr_reader_protected | 39.654 / 39.973 | +0.8% | 40.16 / 48.767 | **+21.4%** | 40.293 / 56.114 | **+39.3%** |
| cfunc_public | 45.35 / 46.501 | +2.5% | 44.357 / 40.238 | **-9.3%** | 45.677 / 46.634 | **+2.1%** |
| cfunc_protected | 32.122 / 32.746 | +1.9% | 31.619 / 36.511 | **+15.5%** | 32.265 / 40.925 | **+26.8%** |
| cfunc_public_two_callers | 24.034 / 23.337 | -2.9% | 23.512 / 20.605 | **-12.4%** | 23.454 / 23.898 | **+1.9%** |
| cfunc_protected_two_callers | 16.18 / 16.014 | -1.0% | 15.846 / 13.344 | **-15.8%** | 16.346 / 17.72 | **+8.4%** |

`--zjit`, M i/s (each pair its own master run; ratio = second / master):

| benchmark | A/A master / master2 | ratio | master / proto | **proto/master** | master / proto2 v3 | **proto2/master** |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| iseq_public | 100.834 / 104.02 | +3.2% | 97.264 / 90.744 | **-6.7%** | 107.589 / 109.175 | **+1.5%** |
| iseq_protected | 27.737 / 27.094 | -2.3% | 28.833 / 38.804 | **+34.6%** | 28.424 / 41.536 | **+46.1%** |
| attr_reader_public | 90.452 / 90.331 | -0.1% | 106.664 / 85.989 | **-19.4%** | 105.539 / 113.52 | **+7.6%** |
| attr_reader_protected | 34.61 / 34.481 | -0.4% | 37.457 / 52.185 | **+39.3%** | 37.861 / 52.628 | **+39.0%** |
| cfunc_public | 63.917 / 66.433 | +3.9% | 70.945 / 64.327 | **-9.3%** | 68.877 / 72.102 | **+4.7%** |
| cfunc_protected | 32.332 / 32.728 | +1.2% | 30.871 / 38.523 | **+24.8%** | 32.004 / 41.191 | **+28.7%** |
| cfunc_public_two_callers | 35.314 / 34.796 | -1.5% | 34.972 / 33.078 | **-5.4%** | 36.166 / 34.539 | **-4.5%** |
| cfunc_protected_two_callers | 15.862 / 16.132 | +1.7% | 15.757 / 14.239 | **-9.6%** | 15.98 / 18.124 | **+13.4%** |

* A/A: within ±3.9% on every row (interpreter ±2.9%).
* **proto2 v3** speeds every protected shape: interpreter +27% to +39%, ZJIT +29% to +46%; the two-caller row +8.4% /
  +13.4%. Its public controls are inside or near the A/A (−4.3% to +7.6%).
* **proto makes the public controls 7–19% slower** in wall time (interpreter iseq −7.4%, attr_reader −13.6%, cfunc
  −9.3%; ZJIT −6.7%, −19.4%, −9.3%), outside the A/A, and its two-caller row is slower than master (−15.8% / −9.6%).
  Callgrind shows no Ir change on the public shapes (165–267 Ir on all builds), so this is not more instructions:
  proto’s `vm_exec_core` is 880 bytes larger than master’s (proto2 v3: 48 bytes larger), the likeliest cause
  being code layout or branch behaviour in the interpreter loop. Not investigated further; proto2 v3 does not show it.
* Wall time on one pinned core with a single run per pair; read each ratio as ± its row’s A/A.

