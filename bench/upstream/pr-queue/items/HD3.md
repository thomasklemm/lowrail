---
id: HD3
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, Duel's pull request comment (.duel.rb, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/duel-comment-results
head: "57616aaee35999f34648a41a3d8383338888197c"
base: master
built_on: "f608fb1"
tracker: [hashie/hashie#662]
depends_on: []
stacked_on:
alternative_of:
impact: "Every hashie PR whose Perf run compares benchmarks gets Duel's report as a comment when the benchmarks pass too, the YJIT and ZJIT reports in one comment; until now a passing PR showed no sign that they ran, which a maintainer asked about on HM5's PR. dblock asked for it there (2026-11-28). Each run posts a new comment and Duel collapses its earlier ones as outdated."
evidence: [bench/upstream/hashie_duel/comment-settings, bench/upstream/hashie_duel/no-comment-662]
rank: 1
risky: false
state: built
pr:
note: "2026-11-29: asked for by dblock on HM5's PR (issuecomment-7243185952). Opens first: its CHANGELOG line assumes PR number 663. Fork test: one comment with both reports on a passing run; on the next push a new comment, the earlier one hidden as outdated, not edited in place."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#662 and what references it"], hits: ["tracker: hashie/hashie#662 (merged): Read each value once in Hashie::Hash#to_hash"]}
passes:
  - {reviewer: astra, head: "57616aaee35999f34648a41a3d8383338888197c", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Code is correct; narrow body, commit message and impact: default also comments on status changes, stale/manual/cancelled runs do not always comment, and missing artifacts cannot promise both reports. Exact replacements and probes in comment-settings/README.md."}
---

# Comment with Duel's report on passing runs too

Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243185952) on #662. By default Duel comments on a pull request only when a benchmark fails or it can't compare, so a pull request whose benchmarks pass shows no sign that they ran.

With `c.comment = :results`, Perf Comment posts the report for every run that compares benchmarks, with the YJIT and ZJIT reports in one comment. Duel doesn't edit its comments: each push gets a new one, and the earlier ones are collapsed as outdated. A change to `.duel.rb` compares the code with itself, so this pull request should get such a comment too.
