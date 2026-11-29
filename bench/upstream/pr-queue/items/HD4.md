---
id: HD4
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, the Perf workflow's Duel jobs (.github/workflows/perf.yml, CONTRIBUTING.md, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/duel-interpreter
head: "0acff0d13bb77c7f5f4d9e109a304c3854e261d6"
base: master
built_on: "f608fb1"
tracker: [hashie/hashie#660]
depends_on: []
stacked_on:
alternative_of:
impact: "Adds a Duel job with the plain interpreter next to the YJIT and ZJIT jobs in hashie's Perf workflow, so a pull request that is slower only without a JIT fails too. On the fork, ten A/A runs passed under all three with no unsettled interpreter verdict, a planted slowdown failed under all three, and the interpreter job took as long as the others (median 132 s)."
evidence: [bench/upstream/hashie_duel/interpreter]
rank: 2
risky: false
state: built
pr:
note: "2026-11-29: asked for by the coordinator. Not to open before HD3 or HDC1 merges; then rebase on that master, recheck the CHANGELOG number (665 assumed, 664 was the latest when built) and get both reviewers' delta confirms. Jobs and reports are renamed to Interpreter, YJIT and ZJIT (the builder's decision: Duel takes report as free text, earlier comments are matched by their marker line, hashie has no required checks); the check names change with them. Fork test on the real workflow: one comment with three reports, earlier comments hidden as outdated. The interpreter's intervals are about 1.4 times YJIT's at the median and no wider at the 90th percentile, so the body says nothing about width. One table with a column per JIT would read better but is a duel-ruby change; noted in the record, not built."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#660 and what references it"], hits: ["tracker: hashie/hashie#660 (merged): Run Duel under ZJIT next to YJIT","references hashie/hashie#660: ruby-grape/grape#3115 (PR, open, dblock): Run Duel under ZJIT next to YJIT"]}
passes:
  - {reviewer: astra, head: "0acff0d13bb77c7f5f4d9e109a304c3854e261d6", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Code and rename accepted; correct CPU limit/sensitivity, no-extra-wait claim, medians and protection wording; qualify missing-comment causality and A/A timing in body/impact. Exact replacements and primary evidence in interpreter/README.md and astra-hd4.tar.gz."}
---

# Run Duel with the interpreter too

The Perf workflow compares the benchmarks under YJIT and under ZJIT. This adds a third job without a JIT, next to the two.

The jobs and their reports are now named Interpreter, YJIT and ZJIT, so the check `Duel (yjit)` becomes `Duel (YJIT)`, and Duel's comment gets a section for each of the three.

On my fork, pull requests that changed only a comment passed under all three in ten runs, a planted slowdown in `method_missing` failed under all three, and the interpreter job took as long as the other two, about two minutes.
