# BT1: the PR body's numbers, measured again (2027-01-01)

The body of BT1's PR (head `b89d6f7828`) has numbers that no record here explains; they were probably written on
2026-12-21. This rerun measures each one. **The change is as good as the body says and holds on current master.**
Each call saves the same number of instructions as in the body, but the body's totals, and so its percentages, don't
reproduce exactly: the rerun gives −30% and −35% where the body has −28% and −32%. Two statements are more precise than
a rerun supports: the Callgrind repeats agree within 0.03%, not 0.01%, and the 1.36x is one value from a range of 1.27x
to 1.40x.

| Claim in the body | Rerun, head against merge base | Merged with current master | Verdict |
| --- | --- | --- | --- |
| `caller`, short path: 391k to 282k (−28.0%, 109k saved) | 362k to 253k (−30.2%, 110k saved) | 362k to 253k (−30.2%) | Saving holds; totals and percentage differ |
| `caller`, ~140 bytes: 427k to 288k (−32.6%, 139k saved) | 402k to 260k (−35.3%, 142k saved) | 401k to 260k (−35.3%) | Saving holds; totals and percentage differ |
| `Exception#backtrace`, short: 403k to 292k (−27.7%, 111k saved) | 374k to 262k (−29.8%, 112k saved) | 374k to 262k (−29.8%) | Saving holds; totals and percentage differ |
| `Exception#backtrace`, ~140 bytes: 440k to 298k (−32.2%, 142k saved) | 414k to 269k (−34.9%, 144k saved) | 413k to 269k (−34.9%) | Saving holds; totals and percentage differ |
| Repeated master runs within 0.01% | 0.02–0.03% over 6 runs, 3 on each of two builds; the two builds' means within 0.01% | 0.02–0.03% | Too tight for single runs |
| `vm_backtrace_to_s`: 18.583k, 18.576k, 25.306k, 1.36x | 37.3k, 37.4k, 50.0k, median 1.34x (1.27x–1.40x) | 37.4k, 37.1k, 50.1k, median 1.32x (1.29x–1.38x) | Ratio holds; absolute rates not reproduced |
| Slower than in 4.0 | master takes 20–23% more instructions than 4.0.10 and runs the benchmark at 0.89x (0.86x–0.93x) | 0.89x (0.84x–0.93x) | Holds |

Instructions are per call on a 50-frame stack. Callgrind counts are means of 3 runs per build. Benchmark figures are
medians of 10 runs, each the best of 10 repeats, with the full range in brackets.

## Benchmark with the JITs

The JITs change nothing here. In the A/A column, one build of master is divided by the other.

| Comparison | Mode | Change, median (range) | A/A, median (range) |
| --- | --- | --- | --- |
| Head against merge base | interpreter | 1.34x (1.27–1.40) | 1.00x (0.96–1.03) |
| | `--yjit` | 1.34x (1.27–1.35) | 1.02x (0.97–1.08) |
| | `--zjit` | 1.33x (1.25–1.39) | 0.99x (0.97–1.01) |
| Merge against current master | interpreter | 1.32x (1.29–1.38) | 0.99x (0.93–1.02) |
| | `--yjit` | 1.33x (1.28–1.40) | 0.99x (0.93–1.03) |
| | `--zjit` | 1.36x (1.28–1.40) | 1.00x (0.98–1.04) |

The head is also faster than 4.0.10: 1.21x (1.15–1.26) in the benchmark, and 16–21% fewer instructions.
Every run is in [wall-summary.txt](wall-summary.txt).

## Why 1.36x and not 1.18x–1.23x: the patch changed

The November runs measured an earlier version of the patch (`5fc1871eec`), which still built the string with
`rb_enc_sprintf` and `rb_str_catf` and let it grow. The current head allocates the string at its exact length and
formats the line number into a stack buffer. Both versions on the same merge base:

| Patch | Benchmark | `caller`, short path | `caller`, 140 bytes |
| --- | --- | --- | --- |
| November's | 1.23x (1.17–1.27) | −22.1% | −22.2% |
| Current head | 1.35x (1.30–1.45) | −30.2% | −35.3% |

The original November pair, rebuilt, gives 1.24x (1.19–1.29) on this orb, so the machine and the base don't explain
the gap.

Stack depth doesn't either. Only November's Callgrind runs used 150 frames; its benchmark already used 50. The head
saves 30% of `caller`'s instructions at 10, 50 and 150 frames ([ir-depth.tsv](ir-depth.tsv)).

Path length does matter. With a temporary directory that makes the benchmark file's path about 138 bytes long, the
head reaches 1.52x (1.47–1.64), probably because master's string then outgrows its first buffer: builds
that format with `sprintf`, 4.0.10 included, need about 23k to 27k more instructions per call between 110 and 140 bytes,
and the head doesn't. The benchmark's normal path is about 47 bytes ([ir-paths.tsv](ir-paths.tsv) has 12 to 200 bytes).

## What the rerun can't settle

* **The body's totals.** The saving per call agrees within 3k instructions on all four rows, but the body's totals
  are 25k to 30k higher on both sides, which lowers its percentages by 2 to 3 points. The script behind the body isn't
  recorded. A different script could explain it: with the 50-frame recursion inside each measured call, `caller`
  takes 374k or 405k on the merge base and the saving stays at 107k to 109k
  ([ir-harness-shapes.txt](ir-harness-shapes.txt)). Builds without the JITs and stock Valgrind 3.24 give totals within
  0.4% of the main runs, so neither explains it.
* **The body's benchmark rates.** 18.6k is half of what this CPU reaches. Nothing tried here comes near it, so it was
  probably another machine, but no record says which.
* **The A/A of 18.583k against 18.576k.** Single runs here differ by up to 5% in the interpreter at the merge base and
  8% on current master, so an agreement within 0.04% is luck or a much quieter machine.

## Method

Everything ran on one a1.xxlarge orb ([machine.txt](machine.txt)). Twelve builds were used:

| Label | Source |
| --- | --- |
| `base-a`, `base-b` | merge base `7bc5bc38c7`, two separate builds |
| `head-x` | PR head `b89d6f7828` |
| `mast-a`, `mast-b` | current master `70bf1e6a5b` (4.2.0dev), two separate builds |
| `merged` | the head merged into `70bf1e6a5b` without conflicts, tree `386ae1afc3` |
| `rel410` | release 4.0.10, `a704b7cd95`, from source |
| `oldpat` | November's `vm_backtrace.c` change on `7bc5bc38c7` |
| `nov-ba`, `nov-hd` | November's base `274cfe719a` and head `5fc1871eec` |
| `nojitb`, `nojith` | merge base and head, configured without the JITs |

* **Builds** ([build.sh](build.sh), [build-nojit.sh](build-nojit.sh)): GCC 14.2.0 at Ruby's default optimization,
  YJIT and ZJIT compiled in except for the last pair.
* **Callgrind** ([bt50.rb](bt50.rb), [cg.sh](cg.sh), [ir.rb](ir.rb), [ir-table.rb](ir-table.rb)): the repository's
  pinned Valgrind 3.19.0, fixed heap, GC off, interpreter. Instructions per call are the whole-process count at 300
  calls minus the count at 100, divided by 200. Paths are exactly 12 and 140 bytes. `caller` returns 52 lines.
  Results: [ir-main.tsv](ir-main.tsv), [ir-stock-valgrind.tsv](ir-stock-valgrind.tsv).
* **Benchmark** ([wall.sh](wall.sh), [tab.rb](tab.rb)): benchmark-driver v0.16.3, the version `make benchmark` uses, on
  the PR's `benchmark/vm_backtrace_to_s.yml` with `--repeat-count 10`. It ran on CPU 14 with the installed Rubies and
  no other measurement running. The order of the builds rotates from run to run.
* **Order** ([all.sh](all.sh)): Callgrind, then the benchmark sets one after another.

Raw runs: `bench/upstream/ruby20261/rerun-2027-01-01/raw.tar.xz` in `thomasklemm/lowrail-data`
at data commit [`fc17efb655`](https://github.com/thomasklemm/lowrail-data/blob/fc17efb65540cc8589071ad86e2edf8e0ada024a/bench/upstream/ruby20261/rerun-2027-01-01/raw.tar.xz)
([how to fetch it](../../../../docs/data.md)).
