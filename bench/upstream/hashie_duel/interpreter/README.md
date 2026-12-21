# A third Duel job for hashie, with the interpreter (HD4, 2026-11-29)

hashie's Perf workflow runs Duel under YJIT and under ZJIT (Ruby 4.0). Queue item [HD4](../../pr-queue/items/HD4.md)
adds the plain interpreter next to them. No performance claim about hashie is made; the numbers below are about the
gate. All timing is from GitHub's runners (Ruby 4.0.10), none local.

## The change

Branch `thomasklemm/duel-interpreter` on thomasklemm/hashie, head `9ce4e8752319ff495670d7e68292fbdfa396d852`, one
commit on hashie master `18fe785` ([patch](head-9ce4e87.patch)). `fae2b1b` (number 666, [patch](head-fae2b1b.patch))
and `a8c0ce3` (667, [patch](head-a8c0ce3.patch)) were the same commit with numbers that sferik's pull requests took
before HD4 could open. `7c7b323` (669) and `edf4426` (670) are spare heads, the same commit again, confirmed
together with this one in case 668 goes too. The fork test and both first reviews used
`0acff0d13bb77c7f5f4d9e109a304c3854e261d6` on master `f608fb1` ([patch](head-0acff0d.patch)); the rebase after HD3
merged changed only the CHANGELOG line's number. Master `18fe785` adds `c.comment = :results`, which the fork test's
base already had.

* `.github/workflows/perf.yml`: the matrix entries become `{ jit: none, report: Interpreter }`,
  `{ jit: yjit, report: YJIT }` and `{ jit: zjit, report: ZJIT }`; the job's name and the `report` input come from
  `matrix.entry.report` instead of `matrix.entry.jit`.
* `CONTRIBUTING.md`: "once under YJIT and once under ZJIT" becomes "once each with the interpreter, YJIT and ZJIT".
* A CHANGELOG line for #668: #665, assumed when it was built, went to an issue sferik opened at 12:24 UTC, #666 to
  his pull request at 12:42 UTC and #667 to another at 12:53 UTC. To recheck right before opening.

**Opened ready as hashie pull request 668 on 2026-11-29 12:59 UTC**, at the 668 head, after both reviewers confirmed
it. The 669 and 670 spare branches are deleted.

On the pull request itself all 16 checks pass, the three Duel jobs among them (`Duel (Interpreter)`, `Duel (YJIT)`,
`Duel (ZJIT)`, 36 s each). They compare nothing there: the pull request changes no `lib`, `benchmarks`, `Gemfile` or
`.duel.rb`, so Duel says "nothing to compare", Perf Comment finds the three artifacts and posts no comment. The
three-report comment is shown by the fork test below, not on the pull request.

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
requires an exact-head confirmation. Evidence: [astra-hd4.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/interpreter/astra-hd4.tar.gz), including scripts, fresh API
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

## thermos-sol HD4: changes on 0acff0d13bb77c7f5f4d9e109a304c3854e261d6

2026-11-29, orb `T-01a22631-66d1-7451-818c-5ab703764ee5`. Both Thermos rubrics applied here, without
delegation. Reviewed the exact remote head, its sole parent `f608fb16a98df6c99471e22b32e5a28bec4d7001`, and
the revised item/record at Lowrail `7800500f617128294ea7d1cd08714f9c44777ba2`. **Implementation accepted;
one body clause still needs narrowing.** The revised last paragraph, impact, title, commit message and CHANGELOG
line are accepted unchanged. Evidence: [thermos-sol-HD4.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/interpreter/thermos-sol-HD4.tar.gz), with scripts, primary
API responses/logs/artifacts, exact reviewed text snapshots, released source and a complete pinned Git bundle.
No fork/upstream writes, settings changes, live reruns or workflow dispatches were made.

### Remaining finding and exact replacement

The second paragraph says Duel's comment "gets a section for each of the three". That overstates delivery when
a job exports no artifact or the download is incomplete. In the actual released 0.3.1 gem, `reports` only globs
directories that exist: there is no matrix enumeration from which it could invent the missing report's section.
`ruby probe/names.rb` supplies only YJIT and ZJIT artifacts to the real `Duel::Comment#run`: one comment posts
with exactly those two sections. No artifacts means no comment. An existing directory with `comment.env` but
no Markdown is a different case: the gem can print its "No report" placeholder there. The primary missing-artifact
runs below independently show why report availability cannot be assumed. This is a text issue, not a new
workflow defect; do not change the workflow to make the claim true.

Smallest fix: replace only the final clause of that paragraph. Exact second paragraph approved:

> The jobs and their reports are now named Interpreter, YJIT and ZJIT, so the check `Duel (yjit)` becomes `Duel (YJIT)`, and Perf Comment combines the available reports.

Everything else in the current public text is accepted. In particular, the corrected last paragraph is a
bounded account of the fork observations, not a future reliability or equal-sensitivity claim. Keeping interval
widths out of this short body is reasonable; they remain in the record with the appropriate qualification.

### Correctness and security rubric

* Read the complete base/head diff, full commit message, `.duel.rb`, Perf/Perf Comment callers, CONTRIBUTING,
  Dangerfile and recent CHANGELOG entries. `probe/names.rb` parses the two actual YAML versions and asserts
  that only the third matrix entry and display/report naming change. Triggers, concurrency, `fail-fast: false`,
  Ruby, Gemfile, thresholds, watched paths, library and benchmark code, and the commenter remain unchanged.
  `jit: none` skips the reusable workflow's JIT-enabling step; the real calibration logs distinguish plain
  `+PRISM`, `+YJIT +PRISM` and `+ZJIT +PRISM` on Ruby 4.0.10.
* Checked Duel's workflows at `3c0c99d95dc2d5620f59e4bb298179422086adf7` and ran the RubyGems 0.3.1 gem
  (SHA256 `6a5363b2ce2dd6c2eaaff99740c5b88ef14cb6dadec06ac71a8dd98563e53355`). `report` is free text;
  artifact upload uses that name, the download glob is `duel-report*`, and report grouping uses directory names.
  `probe/artifacts.py` freshly downloaded all nine latest-attempt artifacts: capitalized Interpreter/YJIT/ZJIT
  names, correct PR/status/policy metadata, and nonempty `duel.md` contents. No case-specific failure was found.
* Old comments are selected by their first marker line, not by headings. The actual gem, with transport alone
  stubbed, posts an uppercase three-report comment and minimizes the real lowercase PR 663 comment's node ID.
  Upstream PR 661 is merged and its current REST comments contain no Duel comment; it is not a second observed
  lowercase transition. The fork's reruns demonstrate successful post-and-hide, not an upstream push transition.
* The label path selects the Perf workflow/head SHA's run ID and reruns that run or its failed jobs; neither
  its shell nor Hashie's callers contain an old-name selector. Branch metadata says `protected: true` but classic
  required contexts are empty, and effective rules are deletion/non-fast-forward only. No current required
  check is orphaned by the rename. Recheck those external settings after the required rebase.
* An interpreter-only failed report plus passing JIT reports produces one aggregate failed comment in the actual
  gem probe. The fifth plant regression, `Mash: read keys with suffixes`, is also a real example of additional
  interpreter detection at benchmark level; the overall planted PR failed in every mode. The new impact does
  not claim the plant failed only without a JIT, nor that every slowdown must cross the statistical gate.
* No privileges are added: benchmark jobs still only read, and the separate default-branch commenter uses its
  existing actions-read/pull-request-write token and released gem, not PR Ruby code. The existing label-rerun job
  alone needs actions-write. A third report joins one comment, rather than creating a third comment; comment
  policy, best-effort hiding and potential notifications are unchanged. Passing fork comments additionally
  depend on the test base's `c.comment = :results`; if only HDC1 merges first, default passing runs stay quiet
  except for status transitions. No outside-fork PR was exercised by this calibration.

### Primary evidence and corrected claims

`python3 probe/recompute.py` checks all 36 saved job summaries and their metadata against freshly fetched job
logs/APIs, then all ten saved comments against primary GraphQL bodies and hiding/edit state. All 30 A/A jobs
succeeded; all six plant jobs failed with regressions and no benchmark errors. The ten attempts are on two
comment-only PRs, not ten independent PRs or a near-threshold sensitivity experiment.

| Recomputed observation | Interpreter | YJIT | ZJIT |
|---|---:|---:|---:|
| A/A final unsettled / 270 | 0 | 2 | 1 |
| A/A median job seconds | 132 | 133 | 131.5 |
| Plant regressions, attempts 1 / 2 | 5 / 5 | 4 / 4 | 4 / 4 |
| Plant job seconds, attempts 1 / 2 | 262 / 266 | 272 / 227 | 240 / 219 |
| Rounded interval width median / p90 / max | .015 / .023 / .034 | .011 / .023 / .047 | .012 / .020 / .045 |

`widths.py runs aa-` reproduces the kept width output byte for byte; independent decimal arithmetic agrees.
The interpreter finished after both JIT jobs by 7, 2, 1 and 2 seconds in four A/A attempts, and by 38 seconds in
plant attempt 2. These are observed completion gaps, not a controlled estimate of added PR latency. The revised
record correctly says the workflow waits for the last job and uses three runners. It also explains `tally.py`'s
upper-middle convention instead of carrying those values as conventional medians.

Loading the exact config gives CPU limit 1.05. The real `Stats.decide` calls classify `[1.051, 1.059]` as
`slower` but the wider equal-center `[1.0475, 1.0625]` as `unsettled` at that limit. The generic 1.02 banner
does not override the CPU setting. The revised record's refusal to infer equal sensitivity/false-positive rates
from pooled widths and ten A/A successes is correct; no new benchmark or Duel change is required here.

For the two missing comments, independently downloaded complete commenter logs and source-run attempt metadata:
run 46255266355 lists zero artifacts at 11:02:53 and exits quietly; its source run had ended at 11:02:39 and
restarted at 11:02:50. Run 46255693320 lists three artifacts at 11:07:55, downloads the capitalized Interpreter
artifact, but another download gets 404; its source ended at 11:07:42 and restarted at 11:07:54. Replacement
uploads occur later. This supports the revised "consistent with" explanation, not proof who removed artifacts.
The zero list precedes name filtering, and the 404 run had already found the new names. No introduced rename
defect was demonstrated, but neither path guarantees that every run publishes all three sections.

### Maintainability, conventions and scope

The implementation is L0: one explicit matrix with distinct execution/report fields, no branch/helper growth,
no duplicated workflow or new abstraction, and no library method to score with flog or RuboCop Metrics. The
three touched files remain 39, 185 and 669 lines; none crosses the file-size gate. Keeping lowercase JIT names
would reduce cosmetic churn, but does not remove the need to name the interpreter report or meaningfully simplify
the matrix. The chosen names are acceptable given the checked consumers; compatibility code is not warranted.

Every title/commit sentence matches the matrix diff. The first body paragraph describes base/head accurately;
paragraph two has only the availability issue above; both revised final-paragraph sentences match the primary
pass/fail and A/A timing evidence. The entire revised impact and the factual portions of note are supported;
the opening hold/rebase and prospective combined-table discussion are decisions, not completed experiments.
CONTRIBUTING changes one existing clause to match the three modes, without new headings or API support claims.
The CHANGELOG line follows the preceding Duel entries under Added with the same attribution and placeholder.
No new code comment is added. `probe/conventions.rb` passes exact-base/diff/whitespace checks and runs the
actual danger-changelog 0.10.1 Keep A Changelog parser over the complete candidate file with no failures.
No heading changed for `toc.check!`. I did not claim a new full local Danger run.

Exact-head fork CI run 46256257152 completed successfully, all 12 jobs on this SHA. Its primary lint log
141325431503 says `124 files inspected, no offenses detected` and `156 files inspected, no offenses detected`;
the configured spelling plugin is included. No `.spellcheck.txt` change is needed. Fresh metadata identifies
Duel 0.3.1 as current (2026-11-22), with 21 stars and 8,887 gem downloads; it is directly relevant as the tool
Hashie already uses. Fresh open issue/PR reads show only HD3/HDC1 as open PRs, no competing interpreter change,
and 665 still returns 404: expected, not reserved. Both remain unmerged and upstream master remains the base.

Limitations: no live workflow was triggered, no outside-fork contributor or future upstream run was tested,
and the large planted slowdown is not a threshold-power study. Ruby subclass/frozen/reentrancy differential
tests are inapplicable because no Ruby contract changes; the YAML and released-commenter probes cover the
changed execution/report contract. The public wording change above still needs recording and confirmation;
after HD3 or HDC1 merges, the rebased head, base, number and external check requirements need their planned
short confirmation. This pass does not authorize opening before that hold clears.

## Astra HD4 rebase: approve on fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22

2026-11-29, `T-01a22631-74dc-7570-9aeb-54fb782fa174`. **Approve the exact head and current title/body;
no replacement text needed.** Fresh remote ref and commit checks confirm this sole-parent replay on master
`18fe7859f4481bfd9cc6ce7ba0f7d135dc2673d5`. The commit's own patch equals the reviewed `0acff0d` patch except
for 665 → 666 in the CHANGELOG entry/link. Full tree/blob checks find only master's HD3 additions plus that
number change; workflow and CONTRIBUTING blobs are identical to the reviewed head. Message and author/date
are preserved, committer is Thomas, GitHub verifies the signature, and trailers are empty. The new `.duel.rb`
and Perf workflow exactly match the fork calibration base's blobs, including `c.comment = :results`.

Read the revised title, every body paragraph, impact and corrected record: earlier CPU-limit/sensitivity,
waiting, medians, protection and missing-comment wording findings are addressed. Approved “and Perf Comment
combines the available reports” unchanged; a fresh actual Duel 0.3.1 probe with the ZJIT artifact absent posts
one comment with only Interpreter and YJIT sections. Transport is stubbed; no live publication occurs.
Effective master rules still require no status checks. At the 12:40 UTC check, sferik's issue 665 (created
12:24:23 UTC) was the latest public issue/PR and 666 returned 404: **666 is next expected, not reserved**.
HD3 is merged, so the opening hold's merge prerequisite is satisfied. No new CI/benchmark run is claimed and
no fork/upstream write occurred. `check.py` and the partial-report probe pass; evidence is retained with the
HDC1 confirmation in [astra-rebase-confirm.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/astra-rebase-confirm.tar.gz).

## thermos-sol HD4 rebase confirmation: approve on fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22

2026-11-29, `T-01a22631-66d1-7451-818c-5ab703764ee5`, current text at Lowrail `ff55e5c6`. **Approve.**
Fetched the branch myself: exact requested head, one commit on `18fe7859f4481bfd9cc6ce7ba0f7d135dc2673d5`.
Against the old head `0acff0d13bb77c7f5f4d9e109a304c3854e261d6`, the complete tree delta is only the merged
HD3 setting/CHANGELOG entry and this entry's 665-to-666 renumbering. Its parent-relative patch is otherwise
unchanged, including the workflow and CONTRIBUTING blobs. Full commit message and author/date are byte-identical;
committer is Thomas, SSH signature is GitHub-verified, trailers are empty, and whitespace checks pass.

The title and complete current body are approved unchanged: paragraph two matches my replacement word for word,
so the previous finding is closed; the last paragraph and impact match my approved `7800500f` snapshots.
Master's new `c.comment = :results` configuration is byte-identical to the calibrated fork base's configuration,
not an untested new gate setting. Fresh effective rules still require no status checks. Issue 665 was opened by
sferik at 12:24:23 UTC; the combined issue/PR list ends at 665 and 666 returns 404. **666 is the next free number
at this read, not reserved.** HD3's merge prerequisite is satisfied; no additional wording changes are requested.

`python3 check.py` and its offline bundled-history replay pass all patch/tree/metadata/text/number assertions.
Shared evidence: [thermos-sol-rebase-confirmations.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/thermos-sol-rebase-confirmations.tar.gz).
This short confirmation carries forward the earlier implementation review and kept calibration; it claims no
new live workflow or exact-head CI result. No fork push, settings change or upstream write was made.

## thermos-sol HD4 renumbering: changes on a8c0ce3b1b1bae0f067e8d91d682964a000a5eff

2026-11-29, `T-01a22631-66d1-7451-818c-5ab703764ee5`: `python3 check.py` passes the exact delta against approved `fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22` (only CHANGELOG entry/link 666 to 667; parent, message, author/date, title/body/impact unchanged; valid signature, no trailers). **Changes solely for the number:** [sferik's PR 667](https://github.com/hashie/hashie/pull/667) took it at 12:53:01 UTC; at 12:54 UTC the latest combined number is 667 and 668 returns 404, so renumber the entry/link to 668 if still free and confirm the resulting head. PR 666 adds eight benchmarks and a competing CHANGELOG insertion, not workflow changes; it requires no wording change to the historical fork observations, but its merge would require conflict/calibration checks. Raw script/output and primary snapshots: [thermos-sol-HD4-667.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/interpreter/thermos-sol-HD4-667.tar.gz). No new runtime/CI result or fork/upstream write is claimed.

## thermos-sol HD4: conditional approvals for 668, 669 and 670

2026-11-29, `T-01a22631-66d1-7451-818c-5ab703764ee5`: `python3 check.py 668`, `669` and `670` all pass. **Approve** `9ce4e8752319ff495670d7e68292fbdfa396d852` for 668, `7c7b32379088180d5204e6180f465bc890136438` for 669, and `edf4426fb77ffe152846eab62d4fbd76a45fc9ea` for 670 **if and only if that head's number is the next free hashie/hashie issue/PR number at opening**. Fetched all three branches; each differs from approved `fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22` only in the CHANGELOG entry/link number. Sole parent `18fe7859f4481bfd9cc6ce7ba0f7d135dc2673d5`, full message, author/date and current title/body/impact at Lowrail `74627d63` are preserved; Thomas committer, GitHub-verified signatures, no trailers, clean whitespace. No text changes or new findings; this carries forward the implementation review, not a new runtime/CI claim or reservation of any number. Raw parameterized script, outputs, commit/diff/tree and API/text snapshots: [thermos-sol-HD4-number-options.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/interpreter/thermos-sol-HD4-number-options.tar.gz). No fork/upstream writes or branch deletions by this reviewer.
