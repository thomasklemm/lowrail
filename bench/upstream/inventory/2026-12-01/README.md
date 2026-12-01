# Inventory of our upstream PRs and issues, 2026-12-01

Every PR and issue by `thomasklemm` created on or after 2026-10-19 (Lowrail's first commit), outside his own
repositories and argos-ri. The ledger's [Counts (2026-12-01)](../../../../docs/upstream/contributions.md#counts-2026-12-01)
and the queue-item updates of that day come from these files.

| File | What |
| --- | --- |
| `meta.json` | search queries, read time (2026-12-01 06:50 UTC), counts (305 PRs, 22 issues) |
| `search.json` | raw search results |
| `prs.json`, `issues.json` | each PR and issue read in full: timeline (merge, close, ready, draft, force-push events with actor), commits with author and committer and the head's checks, comments, reviews, review threads |
| `base-ci.json` | checks on the base branch head of every open PR, to tell our failures from the base's |
| `open-recheck.json` | mergeability and every check of the open PRs, read again at 06:57 UTC (GraphQL reported `UNKNOWN` for ruby/ruby) |
| `repo-activity.json` | the last merged PR in each repo where we have an open PR (06:58 UTC) |
| `landed-notes.json` | how each maintainer-changed merged PR landed, from [merged-audit](../../../../docs/upstream/merged-audit.md#2026-11-27-what-landed-against-our-last-reviewed-heads) |
| `inventory.json`, `inventory.tsv` | one record per PR and issue: status, merged/closed at and by, `landed`, `reworked`, mergeable, failing checks on our head only or also on the base, comments that came after our last word (`waiting_on_us`), queue item, `excluded` (roundhouse-rb/roundhouse) |

Rebuild:

```sh
python3 scripts/fetch.py DIR            # search.json, prs.json, issues.json, base-ci.json, meta.json
python3 scripts/recheck.py DIR          # open-recheck.json
python3 scripts/analyze.py DIR bench/upstream/pr-queue/items   # inventory.json, .tsv; prints the counts per repo
python3 scripts/check_ledger.py DIR docs/upstream/contributions.md bench/upstream/pr-queue/items
```

`waiting_on_us` ignores bots (CodeRabbit, Copilot, Codex, github-actions). A failing check counts as ours only when the
base branch head doesn't fail it too; the ledger records which of those were then traced to the base or to flakes.
