---
id: HD3
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, Duel's pull request comment (.duel.rb, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/duel-comment-results
head: "34cba22f9dd4722c64614f1d0b27b1632a6da206"
merged_head: "34cba22f9dd4722c64614f1d0b27b1632a6da206"
base: master
built_on: "f608fb1"
tracker: [hashie/hashie#662]
depends_on: []
stacked_on:
alternative_of:
impact: "Enables Duel report comments on passing hashie PR runs, as dblock requested on 2026-11-28. Available YJIT and ZJIT reports appear together; outdated heads are skipped. Duel posts a new comment and tries to hide its earlier comments as outdated."
evidence: [bench/upstream/hashie_duel/comment-settings, bench/upstream/hashie_duel/no-comment-662]
rank: 1
risky: false
state: merged
pr: 663
note: "2026-11-29: new head 34cba22f9d after Astra's changes verdict on 57616aaee3: the same tree, only the commit message differs; body, commit message and impact are Astra's approved wording (the default also comments on status changes, outdated heads are skipped, hiding earlier comments can fail, a report can be missing). Earlier: 2026-11-29: asked for by dblock on HM5's PR (issuecomment-7243185952). Opens first: its CHANGELOG line assumes PR number 663. Fork test: one comment with both reports on a passing run; on the next push a new comment, the earlier one hidden as outdated, not edited in place."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#662 and what references it"], hits: ["tracker: hashie/hashie#662 (merged): Read each value once in Hashie::Hash#to_hash"]}
passes:
  - {reviewer: astra, head: "57616aaee35999f34648a41a3d8383338888197c", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Code is correct; narrow body, commit message and impact: default also comments on status changes, stale/manual/cancelled runs do not always comment, and missing artifacts cannot promise both reports. Exact replacements and probes in comment-settings/README.md."}
  - {reviewer: astra, head: "34cba22f9dd4722c64614f1d0b27b1632a6da206", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Remote head verified; tree and parent identical to the first pass; body, impact and wrapped commit message match the approved replacements. 663 remains the expected next number. Evidence in the second-pass record and archive."}
  - {reviewer: thermos-sol, head: "57616aaee35999f34648a41a3d8383338888197c", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: changes, open: "Historical pass: default also comments on status changes; narrow delivery, available-report and hiding claims in body/message/impact. Superseded by the approving pass on the corrected message-only head below. Full evidence in comment-settings/README.md and thermos-sol-comment-settings.tar.gz."}
  - {reviewer: thermos-sol, head: "34cba22f9dd4722c64614f1d0b27b1632a6da206", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: approve, open: "None. Both rubrics self-applied; identical tree verified and actual gem probes cover status transitions, obsolete heads, missing reports and failed hiding. Corrected title/body/commit/impact approved unchanged, including the conditional report expectation. Evidence and live-fork limits in comment-settings/README.md and thermos-sol-comment-settings.tar.gz."}
---

# Comment with Duel's report on passing runs too

Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243185952) on #662. Under Duel's default, a passing run stays quiet unless the last Duel comment had a different status.

`c.comment = :results` enables reports on passing PR runs too. Perf Comment combines the available YJIT and ZJIT reports, skipping outdated PR heads. Duel posts a new comment rather than editing one, then tries to hide its earlier comments as outdated. Changing `.duel.rb` makes Duel compare the code with itself, so this pull request should get a report too.
