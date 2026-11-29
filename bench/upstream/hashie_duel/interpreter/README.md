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
  hashie's master has no required status checks (effective branch rules: deletion and non-fast-forward only; no
  required status checks), so nothing waits on the old names.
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
| A/A, 10 runs | 0 failed, 0 of 270 verdicts unsettled, job 128–158 s (median 132) | 0 failed, 2 of 270 unsettled, job 124–154 s (median 133) | 0 failed, 1 of 270 unsettled, job 126–152 s (median 131.5) |
| CPU plant, 2 runs | 5 and 5 regressed, job 262 and 266 s | 4 and 4 regressed, job 272 and 227 s | 4 and 4 regressed, job 240 and 219 s |

From [tally-interpreter.txt](tally-interpreter.txt), [tally-yjit.txt](tally-yjit.txt) and
[tally-zjit.txt](tally-zjit.txt) (`../tally.py`). The medians here are the mean of the two middle runs; `tally.py`
prints the upper middle one (134 and 132 for the JITs).

* **A/A:** every run says "100% of benchmarks passed" under each of the three. The interpreter never needed a
  second measurement and left no verdict unsettled.
* **Plant:** caught under all three in both runs. The same four benchmarks regress everywhere (reading keys as
  methods on `Mash` and with `KeepOriginalKeys`); in the first run the ratios are 1.56 to 1.62 under the
  interpreter, 1.35 to 1.55 under YJIT and 1.45 to 1.58 under ZJIT. The interpreter also flags
  `Mash: read keys with suffixes` in both runs (1.060 [1.054, 1.065] in the first), which neither JIT does.
* **Run time:** On A/A, the interpreter job took 128–158 seconds (median 132), similar to the JIT jobs. The jobs
  can run in parallel on separate runners, but the workflow waits for the last one; the interpreter finished after
  both JIT jobs in four A/A runs and one planted-regression run. The workflow uses three runners instead of two.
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
the previous attempt's artifacts away first. The timing is consistent with the harness rerunning Perf while Perf
Comment reads its artifacts; these logs do not prove how the artifacts became unavailable. I found no dependency
on the new report names in the failing download path. It is why fork #41 and #42 have four comments each for five
attempts. A push was not tested here (HD3's record covers a push); the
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
same, and its widest is narrower than either JIT's. Hashie sets the per-benchmark CPU limit to 1.05; Duel's generic
report legend still says 1.02. These ten A/A runs do not establish equal sensitivity or false-positive rates. The
width measurements stay in this record; the body makes no claim about them. Ten runs are a small sample; the YJIT job had 16 of 540 unsettled in the 20-run
[ZJIT calibration](../zjit/README.md).

## One table with a column per JIT? (not built)

Three sections of 27 rows each make a reader scroll to compare one benchmark across the jobs. One table with the
benchmark in the first column and a verdict and ratio per job would show at a glance where the jobs disagree, as
with `Mash: read keys with suffixes` above, and would be a third as long. It cannot be done in hashie: Duel's
`comment.rb` joins each report's finished Markdown under a heading. It would be a change to duel-ruby (merging the
reports' data, not their Markdown), to propose there if dblock or sferik want it. Not part of HD4.

## Astra HD4: changes on 0acff0d13bb77c7f5f4d9e109a304c3854e261d6

2026-11-29, `T-01a22631-74dc-7570-9aeb-54fb782fa174`. **Code accepted; text and calibration conclusions need
correction.** No fork or upstream writes, live reruns, or delegated reviews. I left the candidate and original
record unchanged so the builder can apply the wording below. This is not approval to open; the rebase still
requires an exact-head confirmation. Evidence: [astra-hd4.tar.gz](astra-hd4.tar.gz), including scripts, fresh API
responses, 12 Perf attempt log archives, 12 Perf Comment log archives, nine latest report artifacts, and outputs.

### Findings and exact replacements

1. **The interval discussion uses the wrong CPU limit and overstates what A/A proves.** The unchanged `.duel.rb`
   sets `c.measure('cpu', limit: 1.05)`. Duel's generic console/report legend prints the default 1.02, but
   `Lane#limit` uses the metric's override. `probe.rb` loads the real config and runs Duel 0.3.1's `Stats.decide`:
   `[1.03, 1.04]` is `same` at 1.05 and `slower` at 1.02. Equal-center synthetic intervals of widths 0.011 and
   0.015 can give `slower` and `unsettled` at 1.05. This is a boundary demonstration, not a measured loss of
   sensitivity. Replace the interval paragraph's sentences beginning “Against Duel's limit” through “body says
   nothing about width” with: **“Hashie sets the per-benchmark CPU limit to 1.05; Duel's generic report legend
   still says 1.02. These ten A/A runs do not establish equal sensitivity or false-positive rates. The width
   measurements stay in this record; the body makes no claim about them.”** Keeping the 1.4× width detail out of
   the short upstream body is fine; claiming “no worse placed” is not. No Duel fix belongs in HD4.
2. **Parallel jobs do not imply no extra waiting.** Fresh job timestamps show the interpreter finished 7, 2, 1
   and 2 seconds after the later JIT job in four A/A attempts; in plant attempt 2 it finished 38 seconds later.
   Replace the run-time bullet with: **“On A/A, the interpreter job took 128–158 seconds (median 132), similar
   to the JIT jobs. The jobs can run in parallel on separate runners, but the workflow waits for the last one;
   the interpreter finished after both JIT jobs in four A/A runs and one planted-regression run. The workflow
   uses three runners instead of two.”** These are observed completion gaps, not a controlled estimate of
   added PR latency; queueing and different runner speeds prevent that inference.
3. **Separate the passing-run timing from the plant timing in the body, and omit the run count per the PR-text
   rules.** The plant's interpreter jobs took 262 and 266 seconds, not about two minutes. Replace the last
   paragraph with: **“On my fork, comment-only pull requests passed under all three, while a planted slowdown
   in `method_missing` failed under all three. The interpreter job took about two minutes on the comment-only
   runs, similar to the JIT jobs.”** The ten runs are verified; they belong in this record.
4. **Smaller record corrections.** Conventional medians from the ten job durations are Interpreter 132 s,
   YJIT **133 s**, ZJIT **131.5 s**. `tally.py` picks the upper middle observation, explaining the saved 134/132.
   Change those table cells (and identify the tally's convention if retaining its output). The fresh branch API
   reports `protected: true`, not “protection off”; the effective branch rules are only deletion and
   non-fast-forward, with no required checks. Replace the parenthesis in Names with **“effective branch rules:
   deletion and non-fast-forward only; no required status checks”**. The classic `/protection` endpoint returns
   404; that does not mean ruleset protection is off.
5. **The missing-comment explanation is plausible, not established artifact-deletion causality.** Perf attempt
   2 of run 46254682726 ended at 11:02:39; attempt 3 started at 11:02:50. Comment run 46255266355 listed zero
   artifacts at 11:02:53 and the gem said not to comment. Perf attempt 4 of 46254682051 ended at 11:07:42;
   attempt 5 started at 11:07:54. Comment run 46255693320 listed three artifacts at 11:07:55, then got 404 on
   download. These are the claimed 11/12-second gaps. The unchanged download step identifies the run, not an
   attempt, and skips publication after a failed download. The logs do not show who deleted an artifact or prove
   that any was deleted. Replace **“That is this harness racing Perf Comment, not the change”** with **“The
   timing is consistent with the harness rerunning Perf while Perf Comment reads its artifacts; these logs do
   not prove how the artifacts became unavailable. I found no dependency on the new report names in the failing
   download path.”** No workflow change or further live test is needed for HD4's rename on this evidence.

For `impact`, approved replacement: **“Adds a Duel job with the plain interpreter next to the YJIT and ZJIT jobs
in hashie's Perf workflow, adding coverage for benchmark regressions detectable only without a JIT. On the fork,
ten A/A runs passed under all three with no unsettled interpreter verdict; the planted slowdown failed under all
three in both runs. On A/A the interpreter job took 128–158 s (median 132 s), similar to the JIT jobs.”** This
does not promise that every slowdown fails, or claim the plant failed only in the interpreter. The internal
`note`'s measured width comparison and rename explanation are supported; its opening/rebase hold remains required.

### Independent checks and sentence audit

* `fetch.py` uses read-only `gh api`. Branch and commit endpoints confirm the full requested head, sole parent
  `f608fb16a98df6c99471e22b32e5a28bec4d7001`, the three-file diff and the exact commit message. The test bundle
  confirms `ctest/di-base` differs from HD4 only by `c.comment = :results`; the primary PR 41/42 diffs add only
  comments in `mash.rb`, and PR 43 adds the two extra `key?` calls in `method_missing`.
* `python3 analyze.py`: **36 job summaries and metadata match fresh GitHub logs/APIs; 10 comments match primary
  bodies and hiding state.** All 30 A/A jobs succeeded, all six plant jobs failed. The A/A counts are 0/2/1
  unsettled out of 270 per interpreter/YJIT/ZJIT; all A/A jobs used Ruby 4.0.10, with the expected JIT markers.
  Plant regression counts are 5/4/4 in both attempts. Fresh comment `lastEditedAt` values are null and
  `userContentEdits.totalCount` is zero; all but the newest per PR are minimized as outdated. Minimized comments'
  `updatedAt` changes are not evidence of body edits. The A/A comment sizes are 8,263 or 8,427 characters.
* Independent decimal arithmetic reproduces median/p90/max widths: interpreter 0.015/0.023/0.034,
  YJIT 0.011/0.023/0.047, ZJIT 0.012/0.020/0.045. `widths.py` independently rerun agrees. Ten attempts on two
  comment-only PRs on one day support the body as a historical observation, not a reliable false-failure bound
  or equal near-threshold detection power. Per-benchmark rows are not 270 independent PR-level trials.
* `ruby -I source/gem/lib probe.rb` executes actual Duel 0.3.1. Before/after report names, lowercase alternative,
  mixed-case names, an interpreter-only failure, and a blank failed-job report all produce the expected single
  combined comment and status. It uses the real lowercase upstream PR 663 comment's marker and verifies that
  publication hides it regardless of headings. Current REST comments on PR 661 contained no Duel comment;
  I did not claim a second live transition. GitHub transport alone is stubbed; no comment was posted by me.
* Hashie and the exact pinned reusable workflows contain no old-name consumer beyond display/report names.
  The report glob is `duel-report*`, not a case-specific list. All nine freshly downloaded artifacts have the
  expected capitalized names and contain `comment.env` and `duel.md`. `python3 rerun.py` executes the unchanged
  label shell with `gh` stubbed: labeled/failure reruns failed jobs, unlabeled/success reruns the run, other
  combinations do neither. Selection is by Perf workflow/head SHA, not job names. Effective GitHub rules have
  no required checks. Lowercase `interpreter/yjit/zjit` is a reasonable optional smaller rename, but there is no
  demonstrated need to reject the chosen `Interpreter/YJIT/ZJIT` spelling or add compatibility code.
* Title and both commit-message sentences accurately describe the matrix diff. Body paragraph 1 is supported
  by base/head YAML. Paragraph 2 describes the new names and grouping correctly; the complete check names are
  `Duel (Interpreter) / Duel (Interpreter)` and the analogous YJIT/ZJIT names, as the primary jobs confirm.
  Paragraph 3's pass/fail observations are supported, with the timing/count correction above. CONTRIBUTING's
  changed clause matches the matrix, keeps its paragraph on one line, and changes no API support claim.
  CHANGELOG keeps the placeholder and follows the existing Duel entries under Added with attribution. No new
  code comment is added. Ruby override/frozen/subclass exactness probes are inapplicable to this YAML-only
  execution change; the before/after matrix and publication probes exercise its changed contract instead.
* Spelling with the head's actual configuration and vocabulary: `rubocop --only Spellcheck/Spelling
  CONTRIBUTING.md CHANGELOG.md` → **2 files inspected, no offenses detected**. Actual Dangerfile via `danger
  dry_run --base=f608fb16a98df6c99471e22b32e5a28bec4d7001
  --head=0acff0d13bb77c7f5f4d9e109a304c3854e261d6` → **exit 0**, exported errors/warnings/messages/markdowns all
  empty. Used Ruby 4.0.9, RuboCop 1.91.0, rubocop-spellcheck 0.2.0, danger-pr-comment 0.3.0,
  danger-changelog 0.10.1, danger-toc 0.3.0. This is local policy validation, not the hosted suite or a live
  prospective PR. No `.spellcheck.txt` change is needed.
* Fresh GitHub/RubyGems checks: Duel has **21 stars, 8,887 gem downloads**, latest gem **0.3.1 (2026-11-22)**;
  GitHub's latest-release endpoint happens to return the companion `duel-retained-v0.3.1` release. The Duel
  `v0.3.1` annotated tag resolves to the pinned `3c0c99d95dc2d5620f59e4bb298179422086adf7`; Hashie's Duel Gemfile
  pins 0.3.1 and both reusable workflows use that SHA. This small project is directly relevant because Hashie
  already uses it, not an unrelated adoption example. The linked author resolves to Thomas's GitHub account;
  the relative `benchmarks` link exists at the head. No other new project is cited by this candidate.
* At the read, **664 was the latest public issue/PR number; 665 returned 404**. It remains a provisional next
  number, not reserved. The only open PRs were 663 and 664 (both unmerged); the two other open issues concern
  `deep_locate` and a Builder Hash. None implements the interpreter job. Recheck number, base, effective branch
  rules and exact head after the required merge. No fork settings were changed.
