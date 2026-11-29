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
| [HD3](../../pr-queue/items/HD3.md) | `thomasklemm/duel-comment-results` | `57616aaee35999f34648a41a3d8383338888197c` | `.duel.rb`: `c.comment = :results`; CHANGELOG line |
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
