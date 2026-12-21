# hashie: Duel comments on passing runs, Danger stays quiet on empty reports (HD3, HDC1; 2026-11-29)

Two follow-ups dblock asked for on HM5's merged PR on 2026-11-28, after the
[answer on the missing Duel comment](../no-comment-662/README.md):

* [issuecomment-7243185952](https://github.com/hashie/hashie/pull/662#issuecomment-7243185952), on setting
  `c.comment = :results`: "I think it's a good idea! Reassuring to see a comment that says no perf regression and
  reminds contributors that performance matters."
* [issuecomment-7243191677](https://github.com/hashie/hashie/pull/662#issuecomment-7243191677): "Maybe silence danger
  when it doesn't have comments in the same PR, those aren't very useful."

Two candidates, one concern each, both one commit on hashie master `f608fb1`. No performance claim.

| item | branch (thomasklemm/hashie) | head | change |
| --- | --- | --- | --- |
| [HD3](../../pr-queue/items/HD3.md) | `thomasklemm/duel-comment-results` | `34cba22f9dd4722c64614f1d0b27b1632a6da206` (same tree as `57616aa`, which the fork test and the first reviews used; the commit message was reworded after Astra's first pass) | `.duel.rb`: `c.comment = :results`; CHANGELOG line |
| [HDC1](../../pr-queue/items/HDC1.md) | `thomasklemm/danger-comment-empty` | `df1ff06a85a64a15f9b51e746a19057b8cb19265` (same `danger-comment.yml` as `2960c2d`, which the fork test and the first reviews used; the commit message and the CHANGELOG line were reworded after thermos-sol's first pass) | `danger-comment.yml`: `with: comment-empty: false`; CHANGELOG line |

The CHANGELOG lines assume the PR numbers 663 (HD3) and 664 (HDC1); the latest hashie number was 662 when they were
built, and the items open in that order. HD3 opened as PR 663 on 2026-11-29. HDC1 opened as PR 664 on 2026-11-29, after both reviewers approved its reworded head.

## What the tools offer

* **Duel 0.3.1** (`docs/configuration.md`, `lib/duel/cli.rb`; see the [earlier record](../no-comment-662/README.md)):
  `c.comment = :results` makes a run that passed, failed or could not compare say `comment=post`; a run with nothing
  to compare says `comment=change`. `duel comment` never edits a comment: it posts a new one and hides its earlier
  ones as outdated.
* **danger-pr-comment v0.3.0** already has the input: `comment-empty` in `danger-comment.yml` ("Create comments for
  empty reports. Existing report comments are always updated.", boolean, default `true`). Its README: "Set
  `comment-empty: false` in the commenter job's `with` inputs to avoid creating comments for empty reports." So no
  change to the Dangerfile is needed.

## Fork test (thomasklemm/hashie, 2026-11-29 07:11 to 07:19 UTC)

`workflow_run` workflows run from the default branch, so the fork's default branch was `ctest/danger-base` (= HDC1's
head) for the test; Perf Comment on it is master's, unchanged. Danger Comment, normally disabled on the fork, was
enabled for the test. Probe PRs: fork #37 to #40. State of the PRs' comments and all runs:
[fork-state.txt](fork-state.txt); the probe branches are in `probe-branches.bundle`. Afterwards the default branch was
set back to `master`, Danger Comment disabled again, the four PRs closed and the seven `ctest/*` branches deleted.

### Duel (`duel/`)

The real reusable workflows at `3c0c99d` (v0.3.1), Ruby 4.0.10 on GitHub's runners, both JITs.

| fork PR | what | Perf run | reports say | Perf Comment run | result |
| --- | --- | --- | --- | --- | --- |
| #37, push 1 | comment-only change in `lib/hashie/mash.rb`, on a base that is HD3's head | 46236855707, both jobs pass | `comment=post`, `status=passed` ×2 | 46237067572: "commented on pull request 37" | **one** comment, `## yjit` and `## zjit`, each "100% of benchmarks passed" ([pr37-comment-1.md](duel/pr37-comment-1.md)) |
| #37, push 2 | a second comment-only commit | 46237232489, both pass | `comment=post`, `status=passed` ×2 | 46237431289: "commented on pull request 37" | a **second, new** comment ([pr37-comment-2.md](duel/pr37-comment-2.md)); the first is now hidden as outdated, not edited |
| #38 | HD3's head itself against master `f608fb1` | 46236858898, both pass | `comment=post`, `status=passed` ×2 | 46237082075: "commented on pull request 38" | one comment with both reports ([pr38-comment.md](duel/pr38-comment.md)) |

* So on the next push the comment is **not updated in place**: Duel posts a new comment and collapses the earlier one
  (GraphQL `isMinimized: true`, `minimizedReason: outdated`). The PR then shows one open report and a collapsed line
  per earlier run. This differs from what the task brief expected ("updated, not duplicated"); it is how Duel works,
  and the commit message and body say so.
* #38 is the PR that only adds the setting: a change to `.duel.rb` makes Duel compare the code with itself, so the
  upstream PR should get a Duel comment too. It is also Duel's verdict on HD3's exact head: 27 benchmarks, none
  regressed, none unsettled, under both JITs.
* Not tested here: a failing run under `:results` (failures commented before this change, fork tests in
  [../zjit](../zjit/README.md)), and a run with nothing to compare.

### Danger (`danger/`)

Danger Comment ran from HDC1's head; its logs show `COMMENT_EMPTY: false`. Reports per Danger run:
[reports.txt](danger/reports.txt).

| fork PR | push | Danger's report | Danger Comment run | result |
| --- | --- | --- | --- | --- |
| #39 | `Rakefile` change with a CHANGELOG line | empty ("No issues found.") | 46236941749, success | **no comment** |
| #40 | CHANGELOG line that is not a list item (`b513ae4`) | 1 error, 1 markdown; Danger run fails | 46237258321, success | **comment created** with the error ([pr40-comment-errors.md](danger/pr40-comment-errors.md)) |
| #40 | bad line removed (`d2eb4d6`) | empty | 46237367891, success | the **same comment edited** to "No issues found." ([pr40-comment-after-fix.md](danger/pr40-comment-after-fix.md)) |

* Control without the input: on hashie itself every PR of ours with an empty report got a "No issues found." comment
  (the HM1, Duel guard, ZJIT job, HM2 and HM5 PRs; see the [earlier record](../no-comment-662/README.md)).
* Two earlier pushes to #40 were meant to make Danger report something and did not: a `Rakefile` change without a
  CHANGELOG line (`c0313dd`) and a list item without a link or author (`4332171`) both gave an empty report and no
  comment. The second is valid in hashie's `:keep_a_changelog` format, which accepts any list item. The first is
  explained [below](#why-the-probe-without-a-changelog-line-gave-an-empty-report-2026-11-29): the fork's setup, not
  this change.
* The two failed Danger Comment runs in `fork-state.txt` (46236904052, 46236909116) belong to the Duel probe PRs:
  danger-pr-comment refuses a PR whose base is not the default branch ("Current PR base … does not match allowed
  base"). The Duel probes targeted other bases on purpose.
* On the upstream PR itself Danger Comment still runs from master, without the input, so that PR gets one more
  "No issues found." comment. The body says so.

### Why the probe without a CHANGELOG line gave an empty report (2026-11-29)

Asked by the coordinator: could `comment-empty: false` hide the "please update CHANGELOG.md" warning? No. The empty
report came from how the fork probe was set up, and a warning is not an empty report.

* **Cause.** hashie's `danger.yml` runs `danger dry_run` without `--base`, and Danger 9.6.2 then diffs against
  `origin/master` (`lib/danger/ci_source/local_only_git_repo.rb`: "origin/master is expected for base and HEAD for
  head"). On the fork `master` was `812c48c`, six commits behind upstream, so the diff of probe `c0313dd` against it
  has 25 files, `CHANGELOG.md` among them, and danger-changelog saw the changelog as updated. Against upstream
  master `f608fb1` the probe's diff still contains `CHANGELOG.md`, because the probe sat on HDC1's head, which adds a
  CHANGELOG line. So this probe could not have warned on either base.
* **On hashie the warning appears.** PRs there that don't touch the changelog get it: the two most recent are the
  dependabot PRs of 2026-11-23 that bumped the danger-pr-comment workflows, whose Danger comments read "Unless you're
  refactoring existing code or improving documentation, please update CHANGELOG.md." The report of one of them
  (Danger run 45198953059) has `warnings: 1` and a `rendered_markdown` that starts "### Warnings".
* **`comment-empty: false` does not suppress it.** v0.3.0's script treats a report as empty only when its rendered
  text is blank or exactly "No issues found."; the input only stops `createComment` for such a report. Run here: the
  script taken from `danger-comment.yml` at v0.3.0, under Node with GitHub's API stubbed
  ([danger_comment_emulate.js](danger/warning-check/danger_comment_emulate.js)), on three real reports
  ([calls.txt](danger/warning-check/calls.txt)):

  | report | `comment-empty` | no earlier comment | earlier comment |
  | --- | --- | --- | --- |
  | warning (hashie run 45198953059) | `true` or `false` | creates the comment with the warning | updates it |
  | error (fork run 46237229511) | `true` or `false` | creates the comment with the error | updates it |
  | empty (hashie run 46142873556, HM5's PR) | `true` | creates "No issues found." | updates it |
  | empty | `false` | **no call** | updates it to "No issues found." |

  The fork test above shows the error and empty rows with the real workflow; the warning row is shown with the real
  script and a real report, not with a live fork PR.

### CI on the exact heads

The fork's CI ran on a push of each head (as `ctest/duel-base` and `ctest/danger-base`): runs 46236828529 (HD3) and
46236829003 (HDC1), all 12 jobs green each, lint included.

## Astra HD3: changes on 57616aaee35999f34648a41a3d8383338888197c

Reviewed independently on 2026-11-29 in `T-01a22631-74dc-7570-9aeb-54fb782fa174`, without delegation or upstream
writes. **The configuration is right; the body, commit message and impact need narrower wording.** The exact branch
head still matches, and its sole parent is `f608fb16a98df6c99471e22b32e5a28bec4d7001`. The only changes are the
setting and CHANGELOG entry; no added code comment, CONTRIBUTING change, or library behavior change. Loading the
actual candidate configuration with the released gem returns `:results`. dblock's live comment quotes and accepts
precisely that setting. Splitting Danger into its own concern is consistent with the repository's PR rules, although
his second comment suggested doing both in the same PR.

### Demonstrated counterexamples and boundaries

The archive [astra-comment-settings.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/astra-comment-settings.tar.gz) contains downloaded primary sources,
API responses, raw logs/artifacts and the executable probes; names below are relative to its top directory.
`probe-duel.rb` loads the actual RubyGems Duel 0.3.1 code, replacing only its GitHub transport for comment tests.
`probe-duel.log` records these assertions:

* Default `:failures`, passed with no comment history: no post. **Default failed → passed: a new post.** Thus the
  body/commit's "only when a benchmark fails or it can't compare" and unqualified passing silence are false.
* `:results` posts passing, failing and comparison-error reports; two available reports become one comment with
  `## yjit` and `## zjit`. Repeated passing results post again. `nothing_to_compare` stays quiet initially but
  posts a neutral report after a passing comment. A comparison error is not the benign nothing-to-compare case.
* **An outdated head posts nothing**, even with two passing `post` reports. The reusable comment job also excludes
  manual Perf runs and cancelled source runs. The caller has path filters. "Every run" / "each push" in the
  body, commit and impact therefore promise more than the change delivers.
* One early-failed job whose artifact contains only `pr` and blank outputs produces a neutral combined comment
  with "No report: its Duel job failed before it compared." If that artifact is wholly absent, only the available
  report appears; no absent JIT is inferred. With neither usable status, nothing posts. These are existing Duel
  boundaries, not a reason to change hashie's workflow in this PR; say "available reports," not guaranteed pairs.
* `duel: accept` makes the failed comparison exit successfully but preserves `status=failed`; the comment policy
  treats it as passing. The real `slower`/`publish` path gives `change` before HD3 and `post` after it, so an accepted
  regression can produce a new comment under `:results` too. `rerun.py` executes the pinned workflow's actual shell
  with `gh` stubbed: adding the label to a failed run reruns failed jobs, removing it from a successful run reruns
  the run; the other four labeled/unlabeled × success/failure/cancelled combinations do not rerun. No live label or
  workflow was changed. The rerun reads labels anew, and its completed event reaches the same comment workflow.
* Posting and hiding are separate operations. A failed minimize request leaves the new post and old comment
  visible, prints "couldn't hide an earlier comment," and still exits 0. This is best-effort hiding, not an edit.

### Primary fork evidence and its limits

Fetched runs 46236855707, 46237232489 and 46236858898, both artifacts from each, and the logs of comment runs
46237067572, 46237431289 and 46237082075. Each actual report says `comment=post`, `status=passed`; the comment logs
say a comment was posted. The live REST/GraphQL bodies match all three retained Duel comment files. On fork PR 37,
comment 7252350794 is minimized as `outdated`, and the later 7252399380 is a different, visible comment. PR 38's
head is exactly HD3 and its base exactly `f608fb1`; it has the predicted combined report. Duel's `Baseline#watched`
includes the configuration and uses candidate benchmarks/configuration for both versions, corroborating the
code-against-itself explanation. No speed or timing claim follows from this check.

The logs grant Perf only read permissions, while Perf Comment has `Actions: read` and `PullRequests: write`.
The comment workflow uses the default branch and installs the released gem; it does not execute PR code. The
[GitHub workflow_run documentation](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_run)
confirms default-branch execution and write-token availability even when the source workflow cannot write.
The report's PR number plus current head locate the destination, not `workflow_run.pull_requests`.
**PRs 37–40 are same-repository PRs within the fork, not cross-repository fork PRs.** They demonstrate actual
posting/minimizing with that workflow token, not a live outsider-fork run. The cross-fork reasoning is source/docs
inspection, not a newly exercised GitHub authorization claim. The failing/error/neutral/early-failure/label/stale
cases above are offline execution of released code, not newly dispatched live runs.

### Sentence checks and exact replacement

The title and CHANGELOG behavior are accurate. The maintainer-comment URL resolves to dblock's 2026-11-28 request;
the linked PR is merged. The CHANGELOG author's profile resolves. PR 663 is a prospective link, currently 404,
not an existing PR. The body and commit's default-policy and universal-delivery claims are the must-fixes above;
the aggregation, no-edit behavior and self-comparison prediction have direct source and fork evidence. The impact
repeats the same overclaims and must change too. "No sign" should mean no conversation comment, not absent logs
or job summaries: `CLI#publish` also writes `GITHUB_STEP_SUMMARY`.

Keep the title, code and CHANGELOG unchanged. Approved replacement body:

> Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243185952) on #662. Under Duel's default, a passing run stays quiet unless the last Duel comment had a different status.
>
> `c.comment = :results` enables reports on passing PR runs too. Perf Comment combines the available YJIT and ZJIT reports, skipping outdated PR heads. Duel posts a new comment rather than editing one, then tries to hide its earlier comments as outdated. Changing `.duel.rb` makes Duel compare the code with itself, so this pull request should get a report too.

Approved commit-message body, retaining its current subject:

> Under Duel's default, a passing run stays quiet unless the last Duel comment had a different status. Set `c.comment = :results` to enable reports on passing PR runs too. Perf Comment combines the available YJIT and ZJIT reports and skips outdated PR heads. Duel posts a new comment rather than editing one, then tries to hide its earlier comments as outdated.

Approved replacement impact:

> Enables Duel report comments on passing hashie PR runs, as dblock requested on 2026-11-28. Available YJIT and ZJIT reports appear together; outdated heads are skipped. Duel posts a new comment and tries to hide its earlier comments as outdated.

This is a `changes` pass on the stated head, not approval to open after only a body edit: correcting the commit
message changes the head, which needs a confirming pass.

### Currency, ownership and commands (both candidates)

Live GitHub/RubyGems checks on 2026-11-29:

| project | stars | total gem downloads | latest gem release | last repository push |
| --- | ---: | ---: | --- | --- |
| hashie/hashie | 3,035 | 507,213,070 | 6.0.0, 2026-11-11 | 2026-11-28 |
| sferik/duel-ruby (`duel`) | 21 | 8,854 | 0.3.1, 2026-11-22 | 2026-11-29 |
| danger/danger-pr-comment | 0 | 48,944 | 0.3.0, 2026-11-18 | 2026-11-18 |

All are unarchived. These are the actual configured tools, not popularity examples; their small reach does not
make the requested hashie configuration changes irrelevant. **danger-pr-comment is a gem**; the earlier
no-comment-662 record's "not a gem" entry is incorrect. Both cited tool versions remain current. Hashie's two Duel
workflows pin `3c0c99d95dc2d5620f59e4bb298179422086adf7`, which is v0.3.1; its Gemfile pins 0.3.1, as does the
comment workflow's install command. Both Danger workflows reference v0.3.0, resolving to
`645e89bcc7be89ee7e8362166110b05cbced8e59`; hashie's gem dependency itself is unversioned, but the observed run
installed 0.3.0. The current default-branch Duel CLI/comment files and Danger comment workflow are identical to
the released copies checked here.

The live latest-issues list ends at 662; `/issues/663` and `/issues/664` return 404. There are no open PRs and only
open issues 229 and 450, neither about these changes. **663 and 664 are still the expected next numbers**, not
reservations; recheck immediately before opening, particularly if HDC1 opens before HD3's wording is fixed.

Commands and retained inputs: `fetch.py`, `more.py` and `fetch_warnings.py` issue read-only `gh api` calls for
commit patches/messages, branch heads, comments, GraphQL minimized state/edit history, releases/tags, open/latest
issues, runs/jobs/log archives and artifact ZIPs. Sources came from GitHub tarballs at the exact release commits,
contents APIs for candidate files, and RubyGems release downloads. Duel gem SHA-256 is
`6a5363b2ce2dd6c2eaaff99740c5b88ef14cb6dadec06ac71a8dd98563e53355`. `check_evidence.py` verifies retained comment
bodies against the live responses and exact-head CI metadata; both candidates' 12 jobs succeeded, including lint.
`ruby -I source/gem/lib probe-duel.rb` and `python rerun.py` pass; Ruby is local 4.0.9, not a new benchmark pin.
`ruby -I source/danger/lib reporter.rb` and `node probe-danger.cjs` pass. `candidate-check.log` records real config
loading and YAML's boolean `false`. Probe logs, all sources and raw inputs are in the archive. The review touched
no Hashie Ruby method: subclass/duck-type/conversion/frozen/fiber exactness cases are not applicable to these
literal configuration changes; the changed comment-state contracts are probed differentially instead.

## Astra HDC1: approve on 2960c2d70225e1e986d7def1b154bf05dabc28cf

Reviewed independently on 2026-11-29 in `T-01a22631-74dc-7570-9aeb-54fb782fa174`. **Approve the existing title, body,
commit message and CHANGELOG on this exact head; no must-fix.** The live branch matches, with sole parent
`f608fb16a98df6c99471e22b32e5a28bec4d7001`. Only the existing workflow input and CHANGELOG change; no Dangerfile
change, new code comment, abstraction or public Ruby contract. YAML loads the new input as boolean false. The
maintainer asked to silence empty reports; the existing supported input does that without concealing subsequent
findings or pretending an old error is still current after a successful empty report.

### Adversarial differential results

`probe-danger.cjs` extracts and executes the unmodified v0.3.0 workflow JavaScript, with only filesystem/GitHub
transport replaced. The input changes from true to false; the source/head/base/creation guards remain real. The
fixtures use distinct head/base repository IDs to cover cross-repository matching. `probe-danger.log` records:

* First empty report: true creates "No issues found.", false makes no write. A later nonempty report on that PR
  creates a comment. Errors, warnings, messages-only and markdowns-only each create comments with either input.
  Messages/markdowns/warnings exported by the real released Reporter/Renderer also survive.
* Error followed by an empty report: both inputs update the same comment ID to "No issues found." An already
  existing empty report also continues to update. This deliberately does not remove comments created before merge.
* Failed Danger run without a report: the script fails its missing-file check before writing; the actual workflow
  also fails artifact download first if the artifact is absent. An earlier error comment can remain stale in this
  situation **with either input**. HDC1 neither creates nor fixes that existing limitation; do not promise that
  every failed job publishes a report.
* A second PR from the same branch cannot receive the first PR's report: number mismatch is rejected; a PR created
  after the source run is rejected too. A fresh report for the second PR creates its own comment. Ambiguous current
  PR matches fail, and stale heads skip, identically before/after. There is no branch-global "already commented"
  flag that prevents a later first nonempty report.
* Constructed inconsistent JSON with an error array but blank `rendered_markdown` suppresses the first comment
  with false; true instead creates a misleading "No issues found." comment. This is the existing renderer-precedence
  contract, not a lost valid warning introduced by HDC1. The released exporter creates coherent rendered content,
  and the real warning report below is nonempty. No producer of that inconsistent fixture was demonstrated.

### Fork evidence, warning investigation and text checks

Fetched all eight source Danger artifacts underlying the retained comment logs, including the two deliberately
bad-base cases. Run 46236860447 has an empty report and PR 39 has no comment. Run 46237229511 has one error and
one markdown; run 46237327000 has neither. More strongly than timestamps alone, GraphQL `userContentEdits` on
comment 7252377113 returns **both original error and later empty bodies**, exactly matching the retained files;
its comment ID is unchanged. The comment-run logs contain `COMMENT_EMPTY: false`. The two failed commenter jobs
46236904052/46236909116 report the expected base mismatch, not suppression of findings.

Independently checked the addition from Lowrail `4fca017c`: downloaded the actual upstream warning artifact from
45198953059 and empty artifact from 46142873556, read the live comments on PRs 654/655, and ran those reports plus
the fork error through the real script with both inputs and with/without history. **The changelog warning is
created or updated under false, unchanged.** The downloaded warning report is byte-identical to the retained one.
Danger 9.6.2's `DryRun#run` selects local-only Git, and `LocalOnlyGitRepo` defaults to `origin/master`; the actual
fork job logged `danger dry_run` without a base. The fork's master is `812c48c`, six commits behind `f608fb1`.
GitHub compare responses show 25 changed files including CHANGELOG against that old master, three including
CHANGELOG against `f608fb1`, and only Rakefile against HDC1's head. Thus **refreshing fork master alone would not
make that probe warn**, since it also inherits HDC1's CHANGELOG entry. The changelog plugin checks modified/added
files; its keep-a-changelog parser accepts the other probe's ordinary list item. This corroborates the coordinator's
account without treating an empty artifact as evidence that warnings were filtered by the commenter.

Sentence audit: title and CHANGELOG describe creation, while body/commit explicitly preserve updates; together
they accurately describe the input's documented contract. The impact's opening is likewise about new empty
comments, not deleting old ones; its second sentence supplies the update exception. The existing default true,
new boolean false, nonempty creation, empty update, and default-branch timing all match the workflow source and
probes. `workflow_run` uses hashie's default `master`, whose caller lacks the input, so this PR is expected to get
the old empty comment before its change lands. That is a prediction conditional on the ordinary successful run,
not a claim this unopened PR has already run. Its maintainer URL resolves to dblock's 2026-11-28 request. Author
profile resolves; 664 is still only the prospective CHANGELOG link, with ordering/race caveat above. Relevance,
version checks and commands are recorded in the preceding section. No wording or code change requested.

Limits: no new live fork PR, first-time-contributor authorization test, missing-report Actions run, label/rerun,
or workflow dispatch was created. Local script execution and already completed live runs are distinguished above.
No unreviewed fork state was changed. Archive includes scripts/raw outputs; this record is not a timing claim.

## Astra HD3 second pass: approve on 34cba22f9dd4722c64614f1d0b27b1632a6da206

Confirmed on 2026-11-29 in `T-01a22631-74dc-7570-9aeb-54fb782fa174`, after pulling Lowrail `c754d535`.
The live fork branch resolves to this exact head. GitHub's commit responses give both this head and `57616aa`
the identical tree `ab97035a1a15ad27614d51a204073fbff367952e` and parent
`f608fb16a98df6c99471e22b32e5a28bec4d7001`; no code, workflow or CHANGELOG changed. The subject is unchanged.
Programmatic comparisons against this record's approved replacements confirm the item's body and impact match
exactly and the commit-message body matches after whitespace normalization for line wrapping. All first-pass
must-fixes are addressed; the earlier behavioral probes apply to the identical tree, without claiming a fresh CI run.

Read-only `gh api` checks still return 662 as the latest issue/PR and 404 for 663: **663 remains the expected next
number, not reserved**. `python second-pass.py` reports PASS for the remote head, tree, parent, all three texts and
number check. Its script, raw API responses and `second-pass.log` are added to `astra-comment-settings.tar.gz`.
No remaining findings. HDC1 is unchanged and was not re-reviewed; no fork or upstream writes were made.

## thermos-sol HD3: changes on 57616aaee35999f34648a41a3d8383338888197c

Reviewed 2026-11-29 in `T-01a22631-66d1-7451-818c-5ab703764ee5`. Applied both loaded Thermos rubrics myself, as
requested: correctness/security, then maintainability, with no subagents or other threads. Read AGENTS and the
specified DECISIONS sections first. The verdict covers the exact head above and the title/body/impact in the item
at Lowrail `5866f0a5`, unchanged in `4fca017c`. **The setting is correct; changes are required to the claims in the
body, commit message and impact.** No fork settings, branches, runs or upstream posts were changed by this review.
This is historical: HD3 moved to a message-only new head while the review was in progress; the current-head
verdict at the end supersedes this one for opening.

### Findings and sentence checks

* **HD3-1, must fix: the default is not failure-only after it has commented.** The body and commit say Duel comments
  "only when a benchmark fails or it can't compare", and that passing benchmarks show "no sign that they ran".
  The released gem posts on a subsequent passing or neutral status that differs from its last comment, even under
  `:failures`. I reproduced a passing run after a failed comment: one new post. A first passing run has no Duel
  comment, not no evidence: the Perf checks, logs and artifacts still exist. The same overstatement is in `impact`.
* **HD3-2, must fix: "every run" / "each push" promise delivery the workflow does not provide.** Perf has path
  filters and a manual trigger; its pinned comment job only handles non-cancelled `pull_request` source runs with
  reports, and the gem skips an obsolete head. Reruns of the same passing head can post again too. The commit's
  "every run that compared benchmarks" and "Each run gets a new comment", and impact's "Every hashie PR", need the
  same narrowing. Describe the policy, not guaranteed delivery.
* **HD3-3, cut the prediction from the body.** The last sentence's mechanism is correct: `.duel.rb` is watched,
  both versions use the candidate's benchmarks/configuration, and the diff changes neither `lib` nor benchmarks.
  Fork PR 38 really ran the exact head and received both reports. That establishes the fork result, not what a
  future upstream run will deliver. "This pull request should get such a comment too" is unnecessary prediction;
  the evidence belongs here. No change to CONTRIBUTING is required: its Benchmark section explains the guard and
  JITs, not a conflicting comment policy. Adding a comment above the new setting would merely restate it.
* **HD3-4, must fix: hiding is attempted, not guaranteed.** `Comment#hide` logs "couldn't hide an earlier comment"
  if its GraphQL call fails, without undoing the new post or failing the command. The fork demonstrated successful
  hiding, not guaranteed hiding. Say "tries to hide". Likewise combine the **available** reports: an early failed
  Duel job may supply none. The current-head follow-up below runs both boundaries explicitly.
* **Accurate, and worth weighing before merge:** Duel does not edit its earlier report. Source and live GraphQL
  show two different comment IDs on fork PR 37, neither edited; the first is minimized as `outdated`. Repeated
  passing runs/reruns now create new comments where the default stayed quiet after a pass. This means more
  new-comment notification opportunities and collapsed history, not a sticky report. Notification delivery depends
  on subscriptions/settings; no inbox test was performed. Keep this behavior explicit in the body and commit.
* **Title:** "Comment with Duel's report on passing runs too" accurately names the change. **CHANGELOG wording:**
  accurately describes the added passing-run report; author/profile and PR-link syntax match recent entries.
  The number is still prospective, as checked below. **Combining reports and not editing earlier ones:** verified
  by source and live comments, qualified by report availability and best-effort hiding above, not an
  update-in-place defect. **Maintainer/date/link in impact and the opening follow-up sentence:** verified from
  the exact comment endpoint and the linked PR page. dblock explicitly endorsed the offered `c.comment = :results`
  and the combined reports on 2026-11-28. The two settings implement what he asked; his second comment suggested
  doing Danger in the same PR, whereas the requested review scope deliberately keeps them separate.

### Behavior, primary evidence and review gates

Downloaded `duel-0.3.1.gem` from rubygems.org (SHA-256
`6a5363b2ce2dd6c2eaaff99740c5b88ef14cb6dadec06ac71a8dd98563e53355`). Its Config, CLI and Comment files match
the source at `3c0c99d95dc2d5620f59e4bb298179422086adf7`, the SHA in both hashie caller workflows and the
v0.3.1 tag. The reusable commenter installs that exact gem. Ran its unmodified policy/comment code, replacing
only GitHub transport with offline responses/captured writes, using the real PR 38 reports:

| outcome | default `:failures` | `:results` | no prior comment / prior comment |
| --- | --- | --- | --- |
| passed | `change` | `post` | results posts in both cases; default posts only after a different status |
| failed | `post` | `post` | posts a new comment in both cases |
| comparison error | `post`, marked failed | `post`, marked failed | posts when Duel produces the error report |
| nothing to compare | `change`, marked neutral | `change`, marked neutral | no first comment; posts after passed/failed history, not neutral history |

`probe/duel-original-output.txt` in the archive ends:
`PASS: 16 policy cases, 32 old/new status-history cases, combined reports, minimization and stale heads; no network writes`.
Loaded both exact `.duel.rb` versions: only `comment` differs (`:failures` → `:results`), not comparison settings.
The comment-policy change neither accepts regressions nor changes the measurements.

Independently fetched the GitHub API run/job metadata, complete logs and artifacts of Perf runs 46236855707,
46236858898 and 46237232489, and the three corresponding Perf Comment runs in the table above. All six reports
say `comment=post`, `status=passed`. The logs resolve the reusable workflow to `3c0c99d`, install Duel 0.3.1,
download both reports, and log the expected PR number. Live REST and GraphQL comments on closed PRs 37 and 38
match all three kept comment bodies (ignoring a trailing newline only). GraphQL confirms the minimized state and
no edit. PR 38's head is exactly the reviewed head; its reports compare it with `f608fb1`. Its lib/benchmark diff
is empty. PR 37's first passing report has an unsettled timing; it is still an overall pass, not a failure trigger.

Both exact candidate heads are single commits directly on upstream master
`f608fb16a98df6c99471e22b32e5a28bec4d7001`, which was still master when fetched. Independently inspected CI runs
46236828529 and 46236829003: all 12 jobs succeeded on each exact head. Their downloaded Ruby 3.2 lint logs report
`124 files inspected, no offenses detected` and `156 files inspected, no offenses detected`. `git diff --check`
passes for both patches; HD3 parses as Ruby and HDC1 parses as YAML with a boolean false. No CI was dispatched.

**Maintainability:** approve the implementation under the second rubric. One canonical configuration line is the
simplest solution, no new layer/branch/helper, no library/API changes, no added code comments. No touched method
needs Metrics/flog comparison; file-size and branching-growth concerns do not apply. Do not add a Dangerfile edit,
documentation detour or custom comment updater to these changes. Both patches leave library behavior unchanged;
the relevant differential boundary is tool policy/history/configuration timing, not arbitrary Ruby argument
overrides. Exactness checklist items 1–7 do not introduce a new user-object boundary; item 8 was checked through
the trusted default-branch commenter versus PR configuration paths.

**Conventions and currency, checked for both items:** read CONTRIBUTING, current CHANGELOG, Dangerfile, lint
configuration and recent workflow/changelog commits (including `9728d43`, `075009a`, `9e313f3`, `62f869a`).
CONTRIBUTING describes Miscellaneous for CI work, but the current changelog has no such section; recent Danger/CI
changes are under Changed, and the installed danger-changelog 0.10.1 KeepAChangelog parser accepts Added, Changed,
Deprecated, Removed, Fixed and Security, not Miscellaneous. **Keep Changed**, consistent with the actual parser
and maintainer's recent entries; do not introduce Miscellaneous just to follow that stale prose. The parser
accepts the proposed list items; it does not enforce their PR number or factual accuracy.

GitHub's full open-PR list is empty; the two open issues and searches for Duel, Danger comment, comment-empty and
`:results` show no competing candidate. The latest combined issue/PR number is 662; 663 and 664 each return 404.
Thus they remain the expected next numbers in that order, not reservations: recheck immediately before opening.
Checked metadata for hashie, Duel and danger-pr-comment: all unarchived and recently active; RubyGems still lists
6.0.0, 0.3.1 and 0.3.0 respectively as their released versions. These are the actual tools, not reach examples.

**Permissions and fork differences:** HD3 adds no permission. Perf runs PR code with read permissions; the
trusted default-branch commenter downloads reports and installs the released gem, without checking out PR code.
The comment job needs `actions: read` and `pull-requests: write`, already present; the label-rerun job separately
uses existing `actions: write`. Its live log confirms effective read/write permissions and successful hiding.
Source has no same-repository-only PR restriction. Ordinary fork PRs can therefore get these comments through the
base repository's `workflow_run` token (subject to workflow approval and head/report guards), not the fork's
read-only PR token. The fork tests used same-repository branches, not a fresh outside contributor; I did not test
new-contributor approval, notification delivery, missing reports or cancelled/manual runs live. Source and offline
probes establish those policy/guard boundaries, not successful production writes for all of them. More passing
comments are the intended change; the existing privileged artifact trust boundary is not widened.

The code line and existing CHANGELOG wording need no change. The exact current-head text approved below replaces
the old body's claims; do not apply a separate alternative from this historical pass.

### Reproduction and retained evidence

One archive next to this record: [thermos-sol-comment-settings.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/thermos-sol-comment-settings.tar.gz), under
10 MB. It contains reviewed item snapshots, diffs/messages, exact source tarballs and released gems, primary API
responses, run logs and artifact archives, all probes and their outputs. No new performance number is claimed.
Raw data collection scripts are `fetch-source.sh`, `fetch-evidence.sh`, `check-warning.sh`; additional GraphQL edit
history and metadata responses are in `api/`. The source clone is excluded; the base and both head trees are kept
as tarballs, and `source/review-heads.bundle` retains all three reviewed heads and their base for offline Git-based
checks. Runtime-generated Duel probe inputs are reproducible from its kept reports and script. Extracting the
archive into a sibling of this review's scratch directory under `.amp/in/orb-backup/` and running
`RUBY=/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby bash probe/reproduce.sh` passed all probes without
the original clone or network access; the evidence comparison also reads the kept Lowrail comment/report files.
The archive replay output is retained as `probe/archive-replay-output.txt`. Collection and review commands run:

```text
bash fetch-source.sh
bash fetch-evidence.sh
bash check-warning.sh
/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby probe/duel.rb
/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby -r yaml -r json -e 'w=YAML.load_file(ARGV[0]); w["on"]=w.delete(true) if w.key?(true); puts JSON.pretty_generate(w)' source/danger/.github/workflows/danger-comment.yml > probe/danger-workflow.json
node probe/danger.js
/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby probe/evidence.rb
```

Ruby was 4.0.9; Node was v26.13.1. Initial log download needed gh's `--allow-escape-sequences`; the first log
comparison then exposed deliberate sanitization in the kept copies, not different runs. The final evidence probe
matches all kept commenter logs after removing only ANSI colors and blob-redirect lines. Comment bodies match
apart from trailing newline; the three warning-check report files match downloaded artifacts byte for byte.
The first warning-source lookup used the plugin's loader instead of its implementation; corrected to
`lib/changelog/plugin.rb` and retained that source/output. No check failure was suppressed.

## thermos-sol HDC1: changes on 2960c2d70225e1e986d7def1b154bf05dabc28cf

Same reviewer/date/orb and both self-applied Thermos rubrics, but a separate verdict on this exact head and its
unchanged item text. Also read and independently checked the warning explanation added in Lowrail `4fca017c`.
**The workflow input is correct and does not hide the real CHANGELOG warning. Changes are required to the title,
CHANGELOG claim and impact, and to remove the body's guaranteed future-PR outcome.**

### Findings and sentence checks

* **HDC1-1, must fix: describe creation, not all empty comments.** The title "Don't comment with an empty Danger
  report", CHANGELOG's "Danger comments on a pull request only when it has something to report", and impact's
  "PRs no longer get" the empty comment overstate the change. An existing report is still updated to "No issues
  found." on every eligible empty run, not deleted or silenced. The body and commit correctly disclose this
  exception, but the title, changelog and impact must not contradict it. Smallest fix: say "Don't create comments
  for empty Danger reports"; CHANGELOG wording below. Keep the update behavior and the Dangerfile unchanged.
* **HDC1-2, must fix: remove the prediction "so this pull request still gets the old comment".** The premise is
  correct: `workflow_run` uses the trusted default branch, currently master, so this PR's workflow input does not
  apply to its own run before merge. Whether it actually receives a comment depends on a completed Danger run,
  report, destination/head checks and token success. State when the setting takes effect, not a promised comment.
  The opening "every pull request" and commit's "on every pull request" are likewise broader than the documented
  guards; simply describe the empty-report default without a universal delivery promise.
* **Other factual sentences:** the follow-up link resolves to dblock's 2026-11-28 request to silence empty Danger;
  the exact comment and PR page were fetched. The v0.3.0 boolean input exists and defaults to true. It only gates
  creating a new empty report comment. Real non-empty warning/error reports create a comment with false; an
  existing matching bot comment is updated when findings clear. These claims in the body, commit and latter part
  of impact are correct, as the source, docs and executed script show. Author/profile and CHANGELOG list/link
  formatting match hashie's conventions; Changed is appropriate for the reasons in the HD3 section. No additional
  code comment was added or needed. The requested behavior is implemented without altering Danger's checks.

### Warning question, primary evidence and limits

Ran the actual JavaScript extracted from danger-pr-comment's `danger-comment.yml` at v0.3.0, resolved to
`645e89bcc7be89ee7e8362166110b05cbced8e59` in both the tag API and fork job logs. Only filesystem/GitHub transport
is stubbed. Used newly downloaded real artifacts from upstream runs 45198953059 (warning), 46142873556 (empty),
and fork run 46237229511 (error), checking both input values and both history states. Also checked legacy arrays,
messages, markdowns, missing sections, whitespace, rendered overrides, distinct fork/source repository IDs,
stale heads and wrong bases. `probe/danger-output.txt` ends:
`PASS: 36 old/new report/history cases, fork metadata, stale head and base guards; actual v0.3.0 script, no network writes`.

**The real warning is not hidden.** Both true and false create/update its "### Warnings" report. An empty effective
body (blank/whitespace or exactly "No issues found." after trimming) produces no new comment with false, but
updates an existing comment. A string `rendered_markdown` overrides arrays: a deliberately blank override can
suppress creation even with a warning array. That is the tool's documented effective-body contract, not a new
loss of a rendered warning: with true it already displayed "No issues found." instead of those overridden
arrays. Hashie's real exporter produced a non-empty rendered warning in the downloaded upstream artifact.

Confirmed the account of the unsuccessful warning probe against primary source, not the emulator's conclusion:
the actual fork Danger job installed Danger 9.6.2 and danger-changelog 0.10.1 (downloaded both matching-checksum
gems), then ran `danger dry_run`. Its DryRun selects LocalOnlyGitRepo; without `--base`, that class resolves
`origin/master`. The fork's origin/master is `812c48c`, six commits behind `f608fb1`. Recovered probe commits from
the kept bundle and ran the diffs: `origin/master..c0313dd` changes 25 files including CHANGELOG; even
`f608fb1..c0313dd` includes HDC1's own CHANGELOG entry. Only `2960c2d..c0313dd` is Rakefile-only. The plugin checks
modified/added files for CHANGELOG before warning, so this was not a valid missing-changelog test on either
master baseline. I did not rerun a live Danger workflow. Both upstream dependabot PRs 654/655 have the stated
warning in live comments, and their files do not include CHANGELOG. The downloaded warning artifact matches the
new record's file byte for byte. The linkless list-item probe is also explained by the actual KeepAChangelog
parser: any list item is accepted; links and authors are not enforced by that parser.

Fetched all fork Danger and Danger Comment runs in the test window, their jobs/logs/artifacts, and closed PRs
39/40. PR 39 has no comments. PR 40 has one comment ID, created at 07:17:04 UTC and edited at 07:18:19; GraphQL's
`userContentEdits` exposes both revisions, which match both kept bodies (trailing newline aside). The original
revision contains the real artifact's error; the current one is "No issues found.". All commenter logs match the
kept copies after the two documented sanitizations. **Record correction:** there are three failed Danger Comment
runs in fork-state, not two: 46236904052, 46236909116 and 46237277096. All fail the expected default-base check on
the Duel probes, not because of `comment-empty: false`.

The fork's trusted default branch during the test was HDC1's head, as run metadata and `COMMENT_EMPTY: false`
logs show; it is now master and Danger Comment is disabled again. On hashie the input will apply after it reaches
master. Caller permissions already grant `actions: read`, `issues: write` and `pull-requests: write`; the live
comment job log confirms them. The unchanged workflow handles fork-source metadata using the base repository's
trusted token and never executes downloaded report code. This change reduces new empty comments without adding
privileges or changing warning generation. The live fork tests do not cover an outside fork contributor, a live
warning-only run with false, notification delivery, all race conditions or a future upstream run; the offline
actual-script probe covers the warning and current metadata/head/base boundaries without claiming those live
tests. Exact-head CI/lint, ownership/number checks, maintainability and absence of added comments are as verified
independently for this head in the preceding section. Maintainability rubric: approve the implementation; no
simpler correct change than using the existing input, and no structural regression.

### Exact replacement text approved for HDC1

Title and commit subject:

> Don't create comments for empty Danger reports

Body:

> Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243191677) on #662. Danger Comment creates a "No issues found." comment for an empty report by default.
>
> `comment-empty: false` stops creating comments for empty reports. Non-empty reports still get a comment, and existing report comments are still updated to "No issues found." when findings clear. The setting takes effect after merge because Danger Comment runs from master.

Commit body:

> Danger Comment creates a "No issues found." comment for an empty
> report by default. With `comment-empty: false` it creates a comment
> only when the report is non-empty. Existing report comments are
> still updated when findings clear, so they do not remain stale.

CHANGELOG line (keep its section and recheck the prospective PR number):

> * [#664](https://github.com/hashie/hashie/pull/664): Avoid creating comments for empty Danger reports - [@thomasklemm](https://github.com/thomasklemm).

`impact`:

> Avoids creating new Danger comments for empty reports on hashie PRs. Non-empty reports still create comments, and existing report comments are updated when findings clear. Uses danger-pr-comment v0.3.0's existing input, as requested by dblock on 2026-11-28.

These are the smallest text-only corrections; do not change the input or Dangerfile. Amending the CHANGELOG or
commit message produces a new head requiring confirmation. The archived probes and primary evidence above support
the proposed wording, not approval of any unreviewed replacement head.

## thermos-sol HD3: approve on 34cba22f9dd4722c64614f1d0b27b1632a6da206

2026-11-29, same orb `T-01a22631-66d1-7451-818c-5ab703764ee5`, both Thermos rubrics applied here without
delegation. **Approve this exact head and the exact title/body/impact at Lowrail `c754d535`, unchanged.** Fetched
the branch and full commit myself. `git diff 57616aa 34cba22` is empty and both tree IDs are identical; this is
still one commit directly on `f608fb16a98df6c99471e22b32e5a28bec4d7001`. The commit message is the changed
part, not a different setting. The old-head findings above do not block this head's corrected text.

### Independent confirmation of the four boundaries

Read and executed the released gem's source directly, not Astra's account. Extended `probe/duel.rb` and reran the
entire policy/history matrix using the new head's exact configuration. Its output now also shows:

```text
failures, passed, history=failed: posts=1, hidden=1
results, passed, history=none: posts=1, hidden=0
results, passed, history=passed: posts=1, hidden=1
obsolete current head: posts=0; duel comment: no comment (the pull request has moved on since the run)
single-report: posts=1; duel comment: commented on pull request 38
no-reports: posts=0; duel comment: no comment (Duel said not to)
failed minimization: posts=1; hide_attempts=1; exit=0; duel comment: couldn't hide an earlier comment
PASS: 16 policy cases, 32 old/new status-history cases, combined/single/missing reports, minimization failure and stale heads; no network writes
```

1. **Default status transitions:** CLI emits `change` for a passing default run, and Comment posts when its last
   marker differs. The new opening and commit explicitly include the exception. No-history and same-status
   history stay quiet; different-status history posts. This fixes the earlier failure-only/no-sign wording.
2. **Outdated head:** Comment checks the live PR head before comment history or posting. The actual code skips
   an obsolete head with success and no write even for `:results`. The new body, commit and impact say so and no
   longer promise delivery for every push/run. The reusable workflow's manual/cancelled-run guards remain as read.
3. **Missing report:** inspected the reusable workflow's conditional download/setup/comment steps and the gem's
   report glob/merge. With only the actual YJIT artifact, it posts that report, not invented ZJIT content; with no
   reports it posts nothing. Both available reports still combine in one comment. "Available YJIT and ZJIT
   reports" is accurate and does not promise that an early failed job exports a report. The final expectation
   about this configuration-only PR is not a claim that every early job failure has a report.
4. **Hiding can fail:** the transport-stubbed minimization returns nil, so the actual `hide` method warns and the
   command still returns success after posting once. This establishes that "tries to hide" is the right wording.
   It neither edits nor rolls back the new comment. The fork's successful minimization remains an observed case,
   not proof hiding always works.

Each new sentence was checked against those source paths/probes and the already independently fetched requests:
the follow-up link and dblock/date in impact match the live comment; the default exception is exact; `:results`
enables passing-run reports; available reports combine; stale heads skip; new comments are not edits; hiding is
best effort. The title and unchanged CHANGELOG still correctly describe the policy change. The commit repeats
those verified facts, with no additional claim; unwrapping its body produces the same words as the new proposal.

**Prediction decision:** the final body sentence now says this PR "should get a report", not that every upstream
run will post a comment. For this exact diff, only `.duel.rb` and CHANGELOG change: `Baseline#watched` includes
the config, both versions load the candidate's config/benchmarks, and `lib`/benchmarks are identical. Exact-tree
fork PR 38 already exercised that self-comparison. The sentence is a reasonable expected effect of the change,
not evidence that the unopened upstream PR ran or a guarantee against early failure. I approve this wording
unchanged; the earlier recommendation to cut the old "such a comment" prediction is superseded for this text.
The one behavioral tradeoff remains worth weighing: more new comments on passing runs/reruns and their potential
notifications, with best-effort hiding rather than sticky editing. The body makes that choice visible.

Fetched new-head CI run 46238659899: completed success, all 12 jobs successful on this full SHA; its newly
downloaded lint log again has both no-offenses results. No new Perf comparison was dispatched: the historical
fork Perf reports exercise the identical tree, while the policy and failure probes above were rerun on the new
head's config. The archive contains `source/HD3-current.md`, its full message/diff/tree tarball,
`api/HD3-current-runs.json`, current jobs/lint, and the expanded probe/raw output. The two original code lines,
permissions, conventions, ownership and test limitations remain as reviewed above. No new finding under either
rubric; no word change requested for HD3.

### Exact current HD3 text approved unchanged

Title and commit subject:

> Comment with Duel's report on passing runs too

Body:

> Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243185952) on #662. Under Duel's default, a passing run stays quiet unless the last Duel comment had a different status.
>
> `c.comment = :results` enables reports on passing PR runs too. Perf Comment combines the available YJIT and ZJIT reports, skipping outdated PR heads. Duel posts a new comment rather than editing one, then tries to hide its earlier comments as outdated. Changing `.duel.rb` makes Duel compare the code with itself, so this pull request should get a report too.

Commit body (the head wraps these words at 72 columns):

> Under Duel's default, a passing run stays quiet unless the last Duel comment had a different status. Set `c.comment = :results` to enable reports on passing PR runs too. Perf Comment combines the available YJIT and ZJIT reports and skips outdated PR heads. Duel posts a new comment rather than editing one, then tries to hide its earlier comments as outdated.

`impact`:

> Enables Duel report comments on passing hashie PR runs, as dblock requested on 2026-11-28. Available YJIT and ZJIT reports appear together; outdated heads are skipped. Duel posts a new comment and tries to hide its earlier comments as outdated.

## Astra HDC1 second pass: approve on df1ff06a85a64a15f9b51e746a19057b8cb19265

2026-11-29, `T-01a22631-74dc-7570-9aeb-54fb782fa174`. **Approve the exact new title, body, commit message,
CHANGELOG line and impact unchanged**, as read at Lowrail `1cae189f`; no word changes or remaining findings.
The live fork branch matches this head. Direct recursive-tree comparisons against `2960c2d70225e1e986d7def1b154bf05dabc28cf`
find only CHANGELOG.md changed, with one removed/added line; every other file's blob and mode, including
danger-comment.yml, is identical. Both commits have parent `f608fb16a98df6c99471e22b32e5a28bec4d7001`.
The GitHub three-dot compare is not that direct delta: these amended commits diverge from their common parent.

Checked each sentence against the released v0.3.0 workflow and my own actual-script probes, rerun for this pass:

* Title/subject and CHANGELOG now explicitly say **creation** is suppressed. The default-true input and
  `!empty || COMMENT_EMPTY !== 'false'` condition establish the opening body/message claim and the false-input
  effect. The title no longer needs the creation-only interpretation used in my first pass.
* Nonempty reports still create comments, including the real warning/error artifacts and message/markdown-only
  fixtures. Existing comments are updated independently of the flag, including to "No issues found." when a
  successful report clears findings. This supports the body, commit's stale-finding explanation and impact;
  it does not claim to repair missing reports or failed API writes. Those previously demonstrated limits remain.
* "The setting takes effect after merge because Danger Comment runs from master" is accurate: fresh repository
  metadata names master as the default, and its current `workflow_run` caller still lacks `comment-empty`.
  GitHub's default-branch execution contract, already checked above, means the PR's new caller input does not
  configure its own pre-merge commenter. This states when the setting becomes available, not guaranteed delivery
  or retroactive replacement of queued runs.
* Refetched dblock's linked request and date. The input already exists in the pinned workflow. The impact is
  confined to creation and existing-report updates, matching the actual code rather than an all-comments promise.

`python hdc1-second-pass.py` passes remote-head, direct-delta, all-text and number checks;
`node probe-danger.cjs` passes the original true/false differential again. Raw inputs, item snapshot, direct diff,
script and outputs are added to `astra-comment-settings.tar.gz`. No new live run was dispatched and no fresh
exact-head CI result is claimed. HD3 occupies 663 at the approved head; the latest issue/PR is 663 and 664 returns
404, so **664 is still the expected next number, not reserved**. No fork or upstream state was changed.

## thermos-sol HDC1 second pass: approve on df1ff06a85a64a15f9b51e746a19057b8cb19265

2026-11-29, orb `T-01a22631-66d1-7451-818c-5ab703764ee5`. Confirmed the corrections under both Thermos
rubrics here, without delegation. Fetched the remote branch and independently checked its ref through `gh api`:
both resolve to this full head. It remains one commit directly on `f608fb16a98df6c99471e22b32e5a28bec4d7001`.
Against `2960c2d70225e1e986d7def1b154bf05dabc28cf`, only one CHANGELOG line changes in the tree; the workflow is
byte-identical. The title, body and impact at Lowrail `1cae189f`, the full wrapped commit message, and the
CHANGELOG line exactly match the replacements approved above. The line remains under Changed. No finding remains.

Fresh GitHub API responses show HD3 is open as 663, the latest combined issue/PR number; 664 returns 404. Thus 664
is still expected, not reserved. Ran `ruby second-pass-HDC1/check.rb` (Ruby 4.0.9): all exact-head, text, base,
whitespace and number assertions passed. Reran `node probe/danger.js`: all 36 old/new report/history cases and
metadata/head/base guards passed against the actual v0.3.0 script. No new workflows were dispatched and no new
CI result is claimed. No HD3 change or further review was needed, and no fork/upstream writes were made.
The existing `thermos-sol-comment-settings.tar.gz` now also retains `second-pass-HDC1/` with the script, raw
outputs, item/approved-text snapshots and API responses; its pinned Git bundle includes this new head.

## Astra HDC1 rebase: approve on fc32b9576053983142d5b91d48687599efd7442d

2026-11-29, `T-01a22631-74dc-7570-9aeb-54fb782fa174`. **Approve; no replacement text needed.** Fresh GitHub
refs confirm the review branch at this candidate and PR 664 still at approved `df1ff06a85a64a15f9b51e746a19057b8cb19265`.
Its sole parent is master `18fe7859f4481bfd9cc6ce7ba0f7d135dc2673d5`. Comparing each commit against its own
parent gives identical file changes and added/removed lines (only diff indices/hunk positions normalized).
The direct old-head/new-head tree delta equals master `f608fb1` → `18fe785`: only `.duel.rb` and CHANGELOG
change. Full blob assertions confirm both CHANGELOG entries remain, 663 immediately before 664, with all other
blobs and modes unchanged. Message and complete author header/date are byte-identical; committer is Thomas,
GitHub verifies the SSH signature as valid, and trailers are empty. Title/body exactly match the earlier approved
snapshot. Read dblock's “Rebase thx” and confirmed HD3 merged at 12:11:56 UTC.

`python3 check.py` passes both exact-head confirmations; reran the actual Danger v0.3.0 script's true/false
differential successfully. No new CI or live workflow run is claimed, and no fork/upstream write occurred.
Scripts, commit objects/diffs, primary API responses, text snapshots and outputs for both confirmations are in
[astra-rebase-confirm.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/astra-rebase-confirm.tar.gz). Existing released-source fixtures remain in the
earlier evidence archives. The coordinator retains the lease-protected PR-branch update; this review made none.

## thermos-sol HDC1 rebase confirmation: approve on fc32b9576053983142d5b91d48687599efd7442d

2026-11-29, `T-01a22631-66d1-7451-818c-5ab703764ee5`, current text at Lowrail `ff55e5c6`. **Approve.**
Fetched the review branch and PR branch separately: the candidate is exactly this head, with sole parent
`18fe7859f4481bfd9cc6ce7ba0f7d135dc2673d5`; the PR remains at `df1ff06a85a64a15f9b51e746a19057b8cb19265`.
The parent-relative patch has the same files/additions/removals as the approved commit (only blob/index and
hunk/context headers differ). The complete old-to-new head delta is exactly master's merged HD3 delta: its
`.duel.rb` setting and CHANGELOG entry, nothing else. Both CHANGELOG lines survive unchanged, 663 before 664.
The workflow blob is byte-identical to the approved head. Full message and author/date are byte-identical;
committer is Thomas, the SSH signature is GitHub-verified, trailers are empty, and `git diff --check` passes.
Current title/body/impact match the prior approval; title/body also match the live PR. No replacement text needed.

`python3 check.py` passes every assertion, including complete tree equality, and the bundled-history offline
replay also passes. Evidence is in [thermos-sol-rebase-confirmations.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_duel/comment-settings/thermos-sol-rebase-confirmations.tar.gz):
script/output, original and candidate commit objects/diffs/trees, item snapshots, primary API responses and a
complete Git bundle for both confirmations. Confirmed dblock's actual "Rebase thx" comment at 12:12:31 UTC.
This is an exact-delta confirmation, not a new runtime/CI claim; no fork push, settings change, live workflow or
upstream write was made. The candidate is approved for the coordinator's proposed lease-protected update;
the PR branch has not been changed by this reviewer.
