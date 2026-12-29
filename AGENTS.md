# Working on Lowrail

Lowrail measures real open-source Rails apps on Rails main and upstreams small, exact fixes for the avoidable work
it finds, in Rails, Ruby/ZJIT and gems ([README](README.md)). Read [docs/DECISIONS.md](docs/DECISIONS.md) first: it
holds the rules for upstream work, and its first section lists what needs Thomas.

## Rules

1. **Nothing goes upstream without Thomas** unless DECISIONS names a standing approval for that action. Never comment
   on other people's PRs or issues without his approval of that specific comment, except where DECISIONS allows an
   answer someone asked for. Orbs draft and report to the
   coordinating thread; they don't post, ping or notify Thomas.
2. **Upstream PRs go through the queue.** One file per candidate in `bench/upstream/pr-queue/items/`; open only with
   `script/pr-queue open ID`, which checks contribution rules, CI runs, ownership and review passes on the exact head. Never work around a
   refusal.
3. **Claims need evidence you ran.** Every measured number (allocations, instructions, time) in a body or record comes from a kept
   run with an A/A control
   (`script/upstream-bench`, `script/census`, [docs/bench.md](docs/bench.md)), on one Ruby pin per comparison.
   Before reporting done, [scan and publish raw runs](docs/data.md) in `thomasklemm/lowrail-data` and commit their
   paths, sizes, SHA-256s and data commit in `data.tsv` here. Keep summaries, scripts and required fixtures here.
   Allocation and instruction counts are not time.
4. **Exact means exact.** An upstream change behaves as before for every caller the contract covers: run the
   exactness checklist and a differential probe (DECISIONS, Review gates) before review.
5. **Record what was not done and why**: held items, closed PRs and dropped candidates stay in the queue and the
   [ledger](docs/upstream/contributions.md). Don't hide gaps.
6. **Commits** are Thomas Klemm's as author and committer, with no trailers: `script/commit -F MSGFILE` (on Lowrail main, `--push` also rebases, pushes and checks origin). Lowrail commit
   messages name upstream work by queue item ID, never `owner/repo#N` or a PR URL. Run `script/install-fork-hooks DIR`
   on every fork clone before its first push.
7. **Upstream text is short and plain**: PR descriptions, code comments and tests follow DECISIONS, Pull requests.
   Default to zero new code comments (rare exceptions only) and avoid re-indenting unchanged blocks/comments into PR
   diffs. Nothing internal (queue IDs, census numbers, reviewer names, Lowrail) goes upstream.
8. Keep credentials out of measurements. Never dump environments or inspect arbitrary receivers or arguments in results. Fix `script/check-secrets` refusals before committing or pushing.

## Layout

* `script/`: census, `pr-queue`, `ownership`, `upstream-bench`, `commit` and the other tools.
* `bench/upstream/`: queue items and results per topic. `docs/upstream/`: census rounds, bets, leads, the ledger.
* `rubydex-rails/`: Rails conventions for rubydex dead-code detection, prepared for its own gem
  ([design note](docs/rubydex-rails-addon.md)).
* `gem/lowrail-profile.gemspec`: lowrail-profile, the allocation profiler for any Rails app
  ([gem/README-profile.md](gem/README-profile.md)). It ships no lowering code.
* **Archived:** the lowering engine (Rust core, lowering runtime and passes, their tests and gates) and the
  request-pairs driver `bench/request_pairs.rb` left main on 2026-12-21 and are at the tag `engine-archive-2026-12-21`. Restoring it needs Thomas
  ([docs/prototype.md](docs/prototype.md#restoring-the-engine)).
