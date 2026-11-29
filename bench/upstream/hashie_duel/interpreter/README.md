# A third Duel job for hashie, with the interpreter (HD4, 2026-11-29)

hashie's Perf workflow runs Duel under YJIT and under ZJIT (Ruby 4.0). Queue item [HD4](../../pr-queue/items/HD4.md)
adds the plain interpreter next to them. No performance claim about hashie is made; the numbers below are about the
gate. All timing is from GitHub's runners (Ruby 4.0.10), none local.

## The change

Branch `thomasklemm/duel-interpreter` on thomasklemm/hashie, head `0acff0d13bb77c7f5f4d9e109a304c3854e261d6`, one
commit on hashie master `f608fb1` ([patch](head-0acff0d.patch)):

* `.github/workflows/perf.yml`: the matrix entries become `{ jit: none, report: Interpreter }`,
  `{ jit: yjit, report: YJIT }` and `{ jit: zjit, report: ZJIT }`; the job's name and the `report` input come from
  `matrix.entry.report` instead of `matrix.entry.jit`.
* `CONTRIBUTING.md`: "once under YJIT and once under ZJIT" becomes "once each with the interpreter, YJIT and ZJIT".
* A CHANGELOG line for #665, the next free number when it was built (664 was the latest). To recheck when opening.

**Not opened.** It opens after HD3 or HDC1 merges, rebased on that master.

## Names (read from Duel 0.3.1, then run)

* `duel.yml` at the pinned `3c0c99d`: `jit` takes `none` (the default), `yjit` or `zjit` and fails the job on
  anything else. `report` is a free string: the inner job is named `Duel (<report>)` and the artifact
  `duel-report-<report>`. With `report: ${{ matrix.entry.jit }}` as on master, an interpreter entry would be named
  "none", so each entry carries its own `report`.
* `lib/duel/comment.rb`: the reports are `Dir.glob("duel-report{,-*}")`, each under a `## <name>` heading, in the
  glob's sorted order. [names.rb](names.rb) runs the gem's own `reports` and `body` on directories named both ways
  ([names.txt](names.txt)): `Interpreter`, `YJIT`, `ZJIT` come out in that order, and so do the lowercase names.
* Earlier comments are found by their first line (`<!-- duel status=... -->`), not by the reports' names, so a
  comment with `## yjit` and `## zjit` on an open pull request is still hidden as outdated when the next one, with
  the new headings, is posted. The reruns below show the hiding on the fork.
* The checks change name: `Duel (yjit) / Duel (yjit)` becomes `Duel (YJIT) / Duel (YJIT)`, and the same for ZJIT.
  hashie's master has no required status checks (`gh api repos/hashie/hashie/branches/master`: protection off; its
  ruleset has only deletion and non-fast-forward rules), so nothing waits on the old names.
* Perf Comment needs no change: it downloads `duel-report*`, and its rerun job goes by the Perf run, not by a job
  name ([duel-comment.yml](https://github.com/sferik/duel-ruby/blob/3c0c99d95dc2d5620f59e4bb298179422086adf7/.github/workflows/duel-comment.yml)).

Decision (mine): rename, to `Interpreter`, `YJIT`, `ZJIT`. A lowercase `interpreter` next to `yjit` and `zjit`
would also work; the capitalized names are what Ruby itself calls them, and the rename costs nothing that I found.

## Fork test

The real workflow ran on thomasklemm/hashie: base `ctest/di-base` = the head plus `c.comment = :results` (HD3's
line, so passing runs comment too), set as the fork's default branch for the test so Perf Comment ran from it. Three
probe pull requests inside the fork: two A/A (a comment-only change in `lib/hashie/mash.rb`) and the CPU plant from
the earlier calibrations (`key?` three times in `method_missing`). [round.sh](round.sh) reran the A/A runs to five
attempts each and the plant to two; [collect.sh](collect.sh) saved each job's summary (`runs/`, logs in
`logs.tar.gz`). Afterwards the default branch went back to `master`, the probe pull requests were closed and the
branches deleted ([fork-state.txt](fork-state.txt)); the commits are in `probe-branches.bundle`.

| Cohort | Interpreter | YJIT | ZJIT |
|---|---|---|---|
| A/A, 10 runs | 0 failed, 0 of 270 verdicts unsettled, job 128–158 s (median 132) | 0 failed, 2 of 270 unsettled, job 124–154 s (median 134) | 0 failed, 1 of 270 unsettled, job 126–152 s (median 132) |
| CPU plant, 2 runs | 5 and 5 regressed, job 262 and 266 s | 4 and 4 regressed, job 272 and 227 s | 4 and 4 regressed, job 240 and 219 s |

From [tally-interpreter.txt](tally-interpreter.txt), [tally-yjit.txt](tally-yjit.txt) and
[tally-zjit.txt](tally-zjit.txt) (`../tally.py`).

* **A/A:** every run says "100% of benchmarks passed" under each of the three. The interpreter never needed a
  second measurement and left no verdict unsettled.
* **Plant:** caught under all three in both runs. The same four benchmarks regress everywhere (reading keys as
  methods on `Mash` and with `KeepOriginalKeys`); in the first run the ratios are 1.56 to 1.62 under the
  interpreter, 1.35 to 1.55 under YJIT and 1.45 to 1.58 under ZJIT. The interpreter also flags
  `Mash: read keys with suffixes` in both runs (1.060 [1.054, 1.065] in the first), which neither JIT does.
* **Run time:** the interpreter job takes as long as the other two (median 132 s on A/A). The three run in parallel
  on separate runners, so a pull request waits no longer; runner minutes go from two jobs to three.
* **The jobs really differ:** the logs show `ruby 4.0.10 ... +PRISM`, `+YJIT +PRISM` and `+ZJIT +PRISM`.
* **Checks** ([checks.txt](checks.txt)): `Duel (Interpreter) / Duel (Interpreter)`, `Duel (YJIT) / Duel (YJIT)`,
  `Duel (ZJIT) / Duel (ZJIT)`. Artifacts: `duel-report-Interpreter`, `duel-report-YJIT`, `duel-report-ZJIT`.

### One comment, three reports

Each Perf run that Perf Comment could read produced **one** comment with `## Interpreter`, `## YJIT` and `## ZJIT`
sections, in that order ([comments/](comments), list in [comments.tsv](comments.tsv)). Each new comment hid the
earlier ones as outdated; none was edited. A comment with three A/A reports is about 8,300 characters, far below
Duel's 65,000.

Two of the twelve Perf Comment runs posted nothing ([perf-comment-runs.tsv](perf-comment-runs.tsv)): one found 0
artifacts and one got "Not Found" on download. They belong to aa-1's second attempt and aa-2's fourth, which
`round.sh` reran 11 and 12 s after they ended, while Perf Comment was starting; my reading is that the rerun took
the previous attempt's artifacts away first. That is this harness racing Perf Comment, not the change; it is why
fork #41 and #42 have four comments each for five attempts. A push was not tested here (HD3's record covers a push); the
reruns exercise the same post-and-hide path.

## Interval widths ([widths-aa.txt](widths-aa.txt))

[widths.py](widths.py) takes the width of the 99% interval of every benchmark's cpu ratio in the ten A/A runs, 270
per job:

| Job | median | 90th percentile | widest |
|---|---:|---:|---:|
| Interpreter | 0.015 | 0.023 | 0.034 |
| YJIT | 0.011 | 0.023 | 0.047 |
| ZJIT | 0.012 | 0.020 | 0.045 |

The interpreter's typical interval is about 1.4 times YJIT's (0.015 against 0.011), the 90th percentile is the
same, and its widest is narrower than either JIT's. Against Duel's limit (a timing is slower when its interval is
above 1.02) that leaves the interpreter no worse placed than YJIT: 0 unsettled verdicts against YJIT's 2. So the
body says nothing about width. Ten runs are a small sample; the YJIT job had 16 of 540 unsettled in the 20-run
[ZJIT calibration](../zjit/README.md).

## One table with a column per JIT? (not built)

Three sections of 27 rows each make a reader scroll to compare one benchmark across the jobs. One table with the
benchmark in the first column and a verdict and ratio per job would show at a glance where the jobs disagree, as
with `Mash: read keys with suffixes` above, and would be a third as long. It cannot be done in hashie: Duel's
`comment.rb` joins each report's finished Markdown under a heading. It would be a change to duel-ruby (merging the
reports' data, not their Markdown), to propose there if dblock or sferik want it. Not part of HD4.
