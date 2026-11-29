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
| [HDC1](../../pr-queue/items/HDC1.md) | `thomasklemm/danger-comment-empty` | `2960c2d70225e1e986d7def1b154bf05dabc28cf` | `danger-comment.yml`: `with: comment-empty: false`; CHANGELOG line |

The CHANGELOG lines assume the PR numbers 663 (HD3) and 664 (HDC1); the latest hashie number was 662 when they were
built, and the items open in that order.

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

The archive [astra-comment-settings.tar.gz](astra-comment-settings.tar.gz) contains downloaded primary sources,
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
