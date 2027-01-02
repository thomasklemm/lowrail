# Coordinating Lowrail

One Amp thread coordinates the others: it decides, opens PRs, answers maintainers and reports to Thomas. [DECISIONS.md](DECISIONS.md) says what it may do alone and what needs him. This page says how the recurring jobs are done. State is in [STATUS.md](STATUS.md), the [inventory](upstream/inventory.md) and `script/pr-queue status`.

## Threads that report to the coordinator

* **Watcher**, T-01a21e8c-5955-7432-943f-af8de03790de, on GPT-6.2 Sol: full round at 07:00 and 15:00 UTC, Rails slots every 30 minutes, both from [INSTRUCTIONS.md](../bench/upstream/pr-watch/INSTRUCTIONS.md). That file holds the coordinator's thread ID and one line for everything watched.
* **Weekly boot check**, T-01a214d3-58f2-763d-9e3c-2006ad65b6eb: Mondays 05:00 UTC, schedule 7db7f066-735c-523f-87b1-8a661793042e. Its saved prompt holds the coordinator's thread ID.

A new coordinator replaces the ID in both places and tells both threads.

## Open the next Rails fix when a slot is free

1. `script/pr-queue next` names it. Read the item, above all its `note`.
2. If only CHANGELOG files conflict, run `script/pr-queue rebase ID --push` and carry the passes over to the new head, each with the reason. Any other conflict needs a new review.
3. `script/recheck-fixes ID`: each changed test file must pass with the change and fail without it.
4. Put the printed main SHA into the item's `ci:` as `base: "SHA"`, and run `script/ownership ID` if the check is older than three days.
5. `script/pr-queue open ID`, then send Thomas the link.
6. Record it (below).

## Record an opened, merged or closed PR

* `script/pr-queue sync` for the item's state.
* [contributions.md](upstream/contributions.md): the entry in its section, and the counts.
* [inventory.md](upstream/inventory.md): the row, the counts, and the CI paragraph when it changes.
* [STATUS.md](STATUS.md): counts and the order of the waiting fixes.
* `bench/upstream/pr-watch/`: `watch.txt`, the line in `INSTRUCTIONS.md`, and its list of taken slots.
* `script/readme-charts` last, for the README.

Then `git add`, `script/check-secrets FILES`, `script/commit --push -F MSGFILE`. Messages contain no `owner/repo#N` and no last paragraph shaped like "Word: text", which Git reads as a trailer.

## Post or change something upstream

* Read the PR and its comments again right before posting, and rerun every claim on current main.
* Comment: `gh api repos/OWNER/REPO/issues/N/comments -F body=@FILE`. Body: `gh api -X PATCH repos/OWNER/REPO/pulls/N -F body=@FILE`. Don't use MCP tools that open forms.
* Force-push only with `--force-with-lease=BRANCH:OLDHEAD`, after `git range-diff` showed what changed.
* Amp's GitHub subscriptions don't work on repositories without the Amp app, such as rails/rails. The watcher covers those.

## Land a child thread's branch

`git merge --no-ff -m "MSG" origin/BRANCH`, `script/check-secrets FILES`, `git push origin HEAD:main`, then delete the branch. Push the merge before the next `script/commit --push`, which rebases. When `data.tsv` conflicts, keep both sides' lines. Archive the thread once its work is landed and nothing in its orb is still needed.
