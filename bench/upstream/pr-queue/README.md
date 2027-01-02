# Upstream PR queue

One file per prepared PR in `items/<ID>.md`: the metadata, the title and the body exactly as it will be posted.
`script/pr-queue` reads them, checks the gates and opens, readies and syncs PRs. Rules:
[DECISIONS](../../../docs/DECISIONS.md#submission-queue-2026-11-03).

```
script/pr-queue status          every item by state and rank: fork head, passes on it, diff size, mergeability, base drift, next step
script/pr-queue next            the highest-ranked reviewed item whose repo has room
script/pr-queue open ID         opens it ready for review, records pr and state
script/pr-queue ready ID        marks an existing draft ready (only Thomas, except on Shopify/rubydex)
script/pr-queue sync            pulls draft/ready/merged/closed from GitHub
script/pr-queue rebase ID       rebuilds a branch whose only conflicts are CHANGELOG files on the current base
script/pr-queue rebase ID --push  ... and force-pushes it with a lease on the old head, updating head, built_on, note
```

Commit the item files after `open`, `ready`, `sync` and `rebase --push`, with `script/commit`. `status` keeps a blobless clone of each upstream repo under
`.lowrail/pr-queue/` (fetched every run) to compare the fork branch with `head` and run `git merge-tree` against
the current base. MERGE is `clean`, `CHANGELOG-only` (only CHANGELOG files conflict) or `CONFLICT`; `(gh)` marks
GitHub's view when the fork branch couldn't be fetched. BASE-MOVED counts the base commits since `built_on` (or the
merge base) that touch the PR's files, listed below the table: an early warning that upstream moved under it.
An item whose state disagrees with our open PRs on GitHub (a draft or ready item that merged, closed or changed
draft state; a merged or closed one that is open) shows `sync: …` in NEXT and under "Out of date with GitHub or
the ledger", as does a merged item missing from the Merged section of
[contributions.md](../../../docs/upstream/contributions.md), which is kept by hand. Run `sync` and add the ledger
entry; `status` itself writes nothing.

## Ownership check

`script/ownership ID` lists who else may already own the item's problem: open PRs that cross-reference its
`introduced_by` PR (or name its commit), open PRs that name a method the item's branch changes and change the same
file (the def or body of a Ruby `def` or Rust `fn` in non-test files; without a branch, the methods `introduced_by`
changes), and each `tracker` issue or PR with the open PRs and issues that reference it. It
writes the date, what it checked and the hits into the item's `ownership:` line. Read the hits before opening.
`open` refuses, and `status` shows, a reviewed item whose ownership check is missing or older than 3 days. `open` also
refuses an item without `thread:` (the owning thread, where reviews and maintainer feedback go) and a repository whose
AI_POLICY, CONTRIBUTING or PR template bans AI-generated contributions, or can't be read; it prints other mentions of AI
to read first ([DECISIONS](../../../docs/DECISIONS.md#upstream-etiquette)).

## Contribution rules and CI commands

`open` also refuses a reviewed item without these two lines, and `status` shows what is missing:

* `contributing:` is one quoted string with what CONTRIBUTING and the PR template ask of a pull request: tests,
  CHANGELOG, commit format, sign-off, CLA. Without either file, write `"no CONTRIBUTING, no PR template"`.
* `ci:` has the tested SHA in `head` and, in `ran`, a list of quoted strings: the exact test and lint commands from the repository's CI workflow
  that we ran on it, or the URL of a green run of that head in our fork. The test file we changed is not enough. List
  jobs we couldn't run in `skipped` with the reason, for example `["Windows: no Windows machine"]`. A new head needs a
  new run. When the repository has no CI, run and list its own test command.
* `ci: base` is the Rails main SHA that the branch was merged into for the last run of its tests, with and without the change.
  `open` refuses a rails/rails item when main has moved since. `script/recheck-fixes ID` does that run and prints the SHA.

## Rebasing a CHANGELOG-only conflict

`script/pr-queue rebase ID` does what was done by hand for PR59574 and INR436/437/442 on 2026-11-17. It refuses
unless the fork branch is at `head` and `git merge-tree` against the current base conflicts only in CHANGELOG
files. In the bare cache with a temporary index (no checkout touched), it replays each commit of the branch onto
the base: the commit's diff outside CHANGELOG files applied unchanged, and the entry it added to a CHANGELOG put on
top of the base's file, under the same heading it was under (`## [Unreleased]`) or at the top (Rails). The message
stays byte for byte, the author and author date stay, Thomas commits, nothing adds a trailer. It refuses when a
code diff doesn't apply, the branch has a merge, or a CHANGELOG change isn't one entry inserted on top; rebase
those by hand.

It leaves the result at `refs/rebase/ID` in `.lowrail/pr-queue/<repo>.git`, prints the range-diff against the old
head and these checks per commit: code diff identical (added and removed lines), same CHANGELOG entry and nothing
removed, message byte-identical, author and author date kept, committer Thomas, no trailers. It pushes only with
`--push`, and never when a check fails. The coordinator has a standing approval for this push
([DECISIONS](../../../docs/DECISIONS.md#what-needs-thomas)). Run it without `--push` first, read the range-diff, and run the repo's tests on `refs/rebase/ID` if the base moved code the PR touches (BASE-MOVED). `--push` rebuilds
(same trees, a new committer date), force-pushes with `--force-with-lease` on the old head, prepends a dated
entry to `note` and sets `head` and `built_on`; the new head has no passes yet.

## PR numbers in CHANGELOG lines on busy repos

Some repos (hashie, slack-ruby-client) want the pull request's own number in its CHANGELOG line, so the line is
written before the number exists. Right before `open`, check the next free number
(`gh api 'repos/OWNER/REPO/issues?state=all&per_page=1'`, plus one). If the line has another number, fix it and get a
delta confirm from both reviewers on the new head: the diff is one number.

When others open issues or PRs faster than a confirmation round takes (HD4, 2026-11-29: the number went three times
in half an hour), stop renumbering one head at a time (Thomas, 2026-11-29):

1. **Spare heads.** Build several heads that differ only in the number (the next free one and the two after it),
   push the first to the PR branch and the others to spare fork branches, and have both reviewers confirm all of
   them in one pass, each with its own `passes` entries. Right before `open`, the head whose number is the next
   free one becomes the item's `head` and the PR branch; delete the spare branches.
2. **If every spare number is taken** by the time both have confirmed: open the approved head whose number is
   closest, then, once GitHub has assigned the number, push a number-only CHANGELOG fix to the PR. That push needs
   only a delta confirm from both reviewers.

Either way `open` runs on a head both reviewers approved exactly; the number is the only thing allowed to trail.

## Commits without trailers

`script/commit -F MSGFILE` (or `-m MESSAGE`, `--amend` to replace HEAD and keep its author date) commits the staged
index as Thomas Klemm for author and committer through `/usr/bin/git commit-tree`, so Amp adds no Amp-Thread-ID
trailer. It works in Lowrail and in upstream checkouts (run it from there), and checks the new commit before HEAD
moves: author and committer, the message byte for byte, empty `%(trailers:only)`, and in Lowrail no `owner/repo#N`
or issue or PR URL in the message.

`script/install-fork-hooks DIR` copies `script/hooks/fork-pre-push` into an upstream checkout as its pre-push hook
(it refuses to replace another hook). The hook checks each pushed commit that no remote-tracking ref or the pushed-to
branch already has: no `Amp-Thread-ID:` or Amp `Co-authored-by:` trailer, author and committer Thomas Klemm
`<github@tklemm.eu>`. Other contributors' commits that are already upstream pass.

## Body numbers

Every number in a body (objects, Callgrind instructions, benchmark-ips) comes from one
[`script/upstream-bench`](../../../script/upstream-bench) run of the item's base against its head, committed under
`bench/upstream/<topic>/body/<ID>/` next to its benchmark script; `impact` and the body cite that directory. It
measures base twice in every cell and prints "within noise" for a change inside that A/A, which the body then
doesn't claim. A YJIT or ZJIT cell also records compile and invalidation counters around every measured window
and says "not JIT-flat, no claim" when any moved, so a body claims JIT rows only from runs that have the gate.
Usage, method and limits: [body-numbers](../../../docs/upstream/body-numbers.md). Examples:
`form_helper_stack/body/fb1` and `body/am1`. A reviewer checks a body number by rerunning the run's `commands.sh`,
or the whole run into a new directory.

`evidence:` lists relative paths to files or directories, including runs in [lowrail-data](https://github.com/thomasklemm/lowrail-data).
Use the same path in both repositories. The queue checks the local tree and [manifest](../../../data.tsv) offline.
See [raw data](../../../docs/data.md) to retrieve or add a run.
`status` reports a problem for an item in state reviewed, draft, ready, merged or closed whose body
has measured numbers (a unit such as objects, Ir, ns or i/s, a percentage, a factor like 1.3x, or a count with
thousands separators) and no `evidence:` path that exists, and for every listed path that doesn't exist.
Items closed without a PR and the PRs opened before the rule (listed in `script/pr-queue`) are exempt.

## Item file

```markdown
---
id: DC1                       # = file name
repo: rails/rails
fork: thomasklemm/rails       # optional, default thomasklemm/<repo name>
kind: fix                     # fix | perf | docs | restore | feature (a compatibility fix is a fix)
area: Action View, form helpers
reviewer: seanpdoyle          # likely reviewer: usually the author of the change it fixes or touches
thread: T-01a2...             # the Amp thread that builds and owns the item; `open` requires it
branch: thomasklemm/form-tag-helper-token-tag
head: "ab0a99e41a"            # the commit the passes reviewed; quoted, 7–40 hex digits
merged_head: "c0ffee1234"     # merged items: the PR head that landed, which a maintainer may have amended
base: main                    # the branch the PR targets
built_on: "bdb3d96012"        # upstream commit it was built and tested on
introduced_by: 58211          # optional: the upstream PR number or quoted commit SHA that introduced the problem
tracker: [Shopify/ruby#1014]  # optional: upstream issues or PRs that track the problem (owner/repo#N)
ownership: {date: 2026-11-25, checked: [...], hits: [...]}  # written by script/ownership
depends_on: []                # IDs that must be merged first
stacked_on:                   # ID of our PR this one is stacked on (that one must be opened)
alternative_of:               # ID this competes with; only one of them opens
impact: one line, the effect a maintainer cares about
evidence: [bench/upstream/form_helper_stack/body/fb1]  # repo paths with the raw data behind the body's numbers
rank: 2                       # 1 opens first
risky: false                  # true: hot path, concurrency, earlier pushback or critical; name the risk in the review brief
guard_review: true            # optional: the change reviews our own safety guards (a record; it gates nothing)
contributing: "tests required; CHANGELOG entry on top; one commit"  # what CONTRIBUTING and the PR template ask for; `open` requires it
ci: {head: "ab0a99e41a", ran: ["cd actionview && bundle exec rake test", "bundle exec rubocop"], skipped: []}  # the commands the repo's CI runs, run on head; `open` requires it
state: ready
pr: 59667
note:                         # one line: why it is held, superseded, ...
passes:                       # oldest first
  - {reviewer: skeptic, head: "ab0a99e41a", date: 2026-11-05, verdict: approve, open: wording nit applied}
---

# Keep token_tag and method_tag where FormTagHelper can reach them

The body, verbatim, as it is posted.

## For Thomas

Optional, last: what Thomas needs to retell the change. Everything from this heading on is not posted.
```

`reviewer` in a pass: the model review on the other model is `opus` or `astra`, or `thermos-opus` or `thermos-astra`
for a thermos review, which a diff over 200 lines needs ([DECISIONS](../../../docs/DECISIONS.md#required-passes)).
`fable`, `sol`, `thermos-fable` and `thermos-sol` are extra passes, `claude-code` and `thermos` older names, `skeptic` a
same-model pass kept as a record (it fills no slot) and `thomas` Thomas's own review. `opus` and `fable` passes record the
review thread's or subagent's ID in `orb`.
`verdict`:
`approve`, `nits` (no must-fix, optional points listed in `open`) or `changes` (must-fix). Every pass checks each
added code comment, tests and benchmarks included, against [DECISIONS](../../../docs/DECISIONS.md#no-unnecessary-code-comments-in-upstream-prs-thomas-2026-11-10);
a superfluous comment means `changes`. Every factual claim in the body or a comment is backed by a command the
reviewer ran or a link it opened, and a pass on a behaviour change includes a differential probe of old against new
across input types (subclasses and duck-typed objects too) and checks the documented return contract
([DECISIONS](../../../docs/DECISIONS.md#claims-are-checked-behaviour-changes-are-probed-thomas-2026-11-14)). Record a pass on the
head it reviewed. When a fix changes the branch, update `head` to the new commit; the old passes stay in the list
and stop counting. A body-only change keeps the head, so it needs no new code pass, but its text was reviewed by
whichever pass is listed.

A thermos pass can be waived on one head: `waived: [{reviewer: thermos, head: "…", by: coordinator, reason: …}]`.
It counts like an approving pass on that head only.

Items that are already open and ready may have no body.

Migrated passes whose head the old ledger didn't record have `head: unrecorded`; they never count.

## States

```
built -> in-review -> reviewed -> ready -> merged
                                          -> closed
any state -> held | superseded
```

* **built:** branch pushed, body drafted, no pass yet on this head.
* **in-review:** passes are being run on this head.
* **reviewed:** every required pass approves on the current `head` (latest pass per reviewer counts), no
  must-fix. Required: one model review, a thermos review when the diff against the base has more than 200 changed
  lines, and Thomas ([DECISIONS](../../../docs/DECISIONS.md#required-passes)). `open` refuses otherwise.
* **draft**, **ready**, **merged**, **closed:** the PR's state on GitHub; `sync` keeps them current.
* **held:** not to open now; `note` says why and what unblocks it. **superseded:** replaced by another item or PR.

The author moves an item to in-review and reviewed by editing `state`; `status` flags an item whose state
claims more than its passes show, and an item whose fork branch moved off `head`.
