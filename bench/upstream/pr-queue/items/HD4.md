---
id: HD4
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, the Perf workflow's Duel jobs (.github/workflows/perf.yml, CONTRIBUTING.md, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/duel-interpreter
head: "9ce4e8752319ff495670d7e68292fbdfa396d852"
base: master
built_on: "18fe7859f4"
tracker: [hashie/hashie#660]
depends_on: []
stacked_on:
alternative_of:
impact: "Adds a Duel job with the plain interpreter next to the YJIT and ZJIT jobs in hashie's Perf workflow, adding coverage for benchmark regressions detectable only without a JIT. On the fork, ten A/A runs passed under all three with no unsettled interpreter verdict; the planted slowdown failed under all three in both runs. On A/A the interpreter job took 128–158 s (median 132 s), similar to the JIT jobs."
evidence: [bench/upstream/hashie_duel/interpreter]
rank: 2
risky: false
state: built
pr:
note: "2026-11-29: the number moved a third time: sferik opened PR 667 at 12:53 UTC while a8c0ce3b1b (667) was being confirmed (Astra approved it; thermos-sol: changes, for the number only). To stop losing the race, three heads that differ only in the number are up for confirmation at once: 9ce4e87523 (668, on the PR branch), 7c7b323790 (669, branch thomasklemm/duel-interpreter-669) and edf4426fb7 (670, branch thomasklemm/duel-interpreter-670). The one whose number is free right before opening becomes head and the PR branch; the others are deleted. Before that: both reviewers approved fae2b1bd8d, but before it could open sferik opened PR 666 (12:42 UTC, more Duel benchmarks), so the CHANGELOG line now says 667: new head a8c0ce3b1b, which differs from fae2b1bd8d in that number only and needs both confirmations again. sferik's PR adds its CHANGELOG line at the same place, so whichever merges second needs a CHANGELOG rebase. Before that, after HD3 merged (12:11 UTC): rebased by hand on master 18fe7859f4 as head fae2b1bd8d; the commit's diff is the same except that the CHANGELOG line says 666 instead of 665 (sferik opened issue 665 at 12:24 UTC), and the message is byte-identical. Both reviewers' first passes were on 0acff0d13b; they confirm this head and the body before it opens. Earlier, 2026-11-29: asked for by the coordinator. Not to open before HD3 or HDC1 merges; then rebase on that master, recheck the CHANGELOG number (665 assumed, 664 was the latest when built) and get both reviewers' delta confirms. Jobs and reports are renamed to Interpreter, YJIT and ZJIT (the builder's decision: Duel takes report as free text, earlier comments are matched by their marker line, hashie's branch rules require no status checks); the check names change with them. Fork test on the real workflow: one comment with three reports, earlier comments hidden as outdated. The interpreter's intervals are about 1.4 times YJIT's at the median and no wider at the 90th percentile, and ten A/A runs do not establish equal sensitivity (hashie's cpu limit is 1.05), so the body says nothing about width. thermos-sol's first pass (changes, text only) is applied too: the body's second paragraph says Perf Comment combines the available reports, since a comment has only the sections whose reports exist. Astra's first pass (changes, text only) is applied: body paragraph, impact and the record's limit, waiting, median, branch-rule and missing-comment wording. One table with a column per JIT would read better but is a duel-ruby change; noted in the record, not built."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#660 and what references it"], hits: ["tracker: hashie/hashie#660 (merged): Run Duel under ZJIT next to YJIT"]}
passes:
  - {reviewer: astra, head: "0acff0d13bb77c7f5f4d9e109a304c3854e261d6", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Code and rename accepted; correct CPU limit/sensitivity, no-extra-wait claim, medians and protection wording; qualify missing-comment causality and A/A timing in body/impact. Exact replacements and primary evidence in interpreter/README.md and astra-hd4.tar.gz."}
  - {reviewer: thermos-sol, head: "0acff0d13bb77c7f5f4d9e109a304c3854e261d6", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: changes, open: "Reviewed revised text at 7800500f; code, rename and prior corrections accepted under both self-applied rubrics. One body clause remains: replace the promise of three comment sections with 'Perf Comment combines the available reports'; actual released-gem partial-artifact probe posts only two. Exact paragraph, primary evidence and limits in interpreter/README.md and thermos-sol-HD4.tar.gz."}
  - {reviewer: astra, head: "fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Exact replay on 18fe785; own patch changes only CHANGELOG 665 to 666, message preserved. Corrected title/body/impact and record accepted, including available-reports clause verified with real gem partial-artifact probe. Calibration config matches new master; no required checks; 666 next expected at 12:40 UTC. Rebase evidence in interpreter/README.md and comment-settings/astra-rebase-confirm.tar.gz."}
  - {reviewer: thermos-sol, head: "fae2b1bd8d142cd4a591ee72ebeea87e58f0cb22", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: approve, open: "None. Exact head/merged-HD3 parent verified; own patch unchanged except CHANGELOG 665-to-666, message and author-date preserved, verified SSH signature, no trailers. Full current body and impact approved; previous wording finding closed. Config matches calibrated fork base, no required checks, and 666 is the next free number at the read. Evidence in the rebase-confirmation record and shared archive."}
  - {reviewer: astra, head: "a8c0ce3b1b1bae0f067e8d91d682964a000a5eff", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Fresh ref and full-blob comparison confirm only CHANGELOG entry/link 666 to 667 versus fae2b1bd; parent 18fe785, message, author/date and title/body unchanged. At 12:49 UTC latest public number was 666 and 667 returned 404. Open/unmerged PR666 adds eight benchmarks and a neighboring CHANGELOG entry; no current text change needed, but recheck conflicts/calibration if it merges first."}
  - {reviewer: thermos-sol, head: "a8c0ce3b1b1bae0f067e8d91d682964a000a5eff", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: changes, open: "Only blocker: 667 was taken by sferik at 12:53 UTC. At 12:54 UTC 668 returned 404; renumber the CHANGELOG entry/link and confirm the resulting head. Exact check passes: only 666-to-667 versus approved fae2b1bd; parent/message/author-date/title/body/impact unchanged, valid signature/no trailers. PR666's eight benchmarks require no current text change. Evidence in interpreter/README.md and thermos-sol-HD4-667.tar.gz."}
---

# Run Duel with the interpreter too

The Perf workflow compares the benchmarks under YJIT and under ZJIT. This adds a third job without a JIT, next to the two.

The jobs and their reports are now named Interpreter, YJIT and ZJIT, so the check `Duel (yjit)` becomes `Duel (YJIT)`, and Perf Comment combines the available reports.

On my fork, comment-only pull requests passed under all three, while a planted slowdown in `method_missing` failed under all three. The interpreter job took about two minutes on the comment-only runs, similar to the JIT jobs.
