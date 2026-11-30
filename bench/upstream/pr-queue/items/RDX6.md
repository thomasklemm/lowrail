---
id: RDX6
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: resolution, lexical constant lookup
reviewer:
branch: todo-lexical-scope-retry
head: "d260b249b0"
base: main
built_on: "c7d71c99fc"
tracker: ["Shopify/rubydex#1087", "Shopify/rubydex#1088"]
depends_on: []
stacked_on:
alternative_of:
impact: "bare constant reads inside a compact class whose outer namespace is only implied (Zeitwerk directory namespaces) get their reference recorded; on the census apps 12 false dead-code candidates in Chatwoot, and find references for those constants"
evidence: [bench/upstream/rubydex_census/census-2026-11-30.tar.gz, bench/upstream/rubydex_census/combined-vs-fix.txt, bench/upstream/rubydex_census/stack-1101]
rank: 1
risky: false
state: superseded
pr:
note: "Dropped 2026-11-30 (Thomas left the decision to the coordinator): on #1101's order check RDX6 moves the order dependence instead of removing it, so the case belongs to vinistock's fixed-point stack. Both cases were posted as a heads-up on #1101 (https://github.com/Shopify/rubydex/pull/1101#issuecomment-7279435862), without the fix or an offer of tests, which would fail in the default order there. 2026-11-30, checked on vinistock's order check (#1101 c1a62e9c78, #1102 913bfadd29): RDX6 fixes the default order but Perturbation::Kinds seed 5 loses the reference again on #1101, and on #1102 the default order is wrong again, so it moves the order dependence instead of removing it (bench/upstream/rubydex_census/stack-1101). Recommendation: drop it in favour of the fixed-point work and offer the case as a fixture on #1101 (comment draft for Thomas in docs/upstream/rubydex-census.md). Held 2026-11-30: thermos-sol approves code and body but DECISIONS forbids code a maintainer is reworking (#1101/#1102, vinistock, drafts idle since 2026-11-10); opens only with a Thomas exception or after that work lands. Both reviewers approve the head and this body. Overlap checked 2026-11-30: #1088 head 145bbca and vinistock draft #1102 head (stacked on #1101, both idle since 2026-11-10, fixed-point resolution rework) fail the same test; merge-tree clean against #1091, #1088, #1101/#1102 and #1074, conflicts only with #937 (which conflicts with main already). Found by the 2026-11-30 rubydex census (docs/upstream/rubydex-census.md). Not covered by #1088 (its head 145bbca fails the same test). Open after thermos-sol and Astra approve head and body."
ownership: {date: 2026-11-30, checked: ["open PRs naming resolving_references_inside_a_compact_namespace_that_starts_as_a_todo that change rust/rubydex/src/resolution.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#1087 and what references it","Shopify/rubydex#1088 and what references it"], hits: ["tracker: Shopify/rubydex#1087 (open): Constant reference unresolved inside a class nested in its own superclass when the outer namespace is only implied by compact definitions","references Shopify/rubydex#1087: Shopify/rubydex#1088 (PR, open, efegokdemir): fix(resolution): resolve constants under implicit namespaces"]}
passes:
  - {reviewer: astra, orb: "T-01a22bf8-0a94-7215-80b7-88ec23b7a4ed", head: "d260b249b0", date: 2026-11-30, verdict: nits, open: "no demonstrated regression; replaced the unmeasured Rails sentence with the body now in this item; differential on Rails, Zeitwerk, RBS, RuboCop, Discourse, Chatwoot, Forem (both backends agree, only Chatwoot changes: +29 reverse references, 13 false dead candidates removed, nothing lost); unknown-heavy synthetic first resolve 58 to 92 ms debug (100 Todos x 100 unknowns), Chatwoot unchanged within noise, accepted; pre-existing boundary: an earlier top-level X = 99 still wins, separate work. Evidence in the reviewing orb: .amp/in/orb-backup/RDX6-astra-evidence.tar.gz, SHA256 93d2167b9cd34c42dbc1207c56399dafde3f9c72734808cc14e0c8f96a73be6a"}
  - {reviewer: thermos-sol, orb: "T-01a22bf7-fbd6-7718-a979-1ab86b3594cd", head: "d260b249b0", date: 2026-11-30, verdict: changes, open: "opening only: code and the body below approved (corrected report: same body Astra approved); DECISIONS forbids touching code a maintainer is reworking (vinistock drafts #1101/#1102 cover deferred conclusions and Todo creation); hold until that lands or Thomas grants an exception; no Fixes #1087. Pre-existing boundaries, not introduced: outer Todo via class << ::Object inside A::B, and a top-level X winning the Object fallback. Differential Rails, Chatwoot, Discourse, Solidus, RuboCop, RBS: only Chatwoot changes (869 to 856 dead, +29 back-links, 8 sites resolve, nothing lost). Discourse resolve medians base .371 s, A/A .360 s, head .373 s; synthetic unknown-heavy debug 50 to 80 ms. Evidence in the reviewing orb: .amp/in/orb-backup/rdx6/evidence.tar.gz SHA256 d4986837dbf7302ef704f7fdbf4e240926297c0adf62b89a3502b5c7a6ee8dd6"}
---

# Retry lexical constant lookups while their scope is still a Todo

With `class A::B; X = 1; X; end` in one file and `class A::B::C; end` in another, but no `module A`, `A::B` can initially be a Todo. The bare `X` lookup then gives up before that Todo is promoted, so the declaration has no recorded reference and appears in `dead_code_candidates`.

Retry unsuccessful lexical lookups while their enclosing namespace is a Todo, as qualified constant lookups already do. This lets the reference resolve after promotion. Directory-only namespaces created by Zeitwerk in Rails apps can produce this source shape.

## For Thomas

Repro: `class A::B; X = 1; X; end` in one file and `class A::B::C; end` in another; `A::B::X` has no references and is reported dead. With `module A; end` anywhere it works. Found in Chatwoot (`Captain::Assistant::AUTO_RESOLVE_MODES` and 11 others). The fix: in `run_resolution`, when the lexical lookup fails and the enclosing namespace is still a Todo, return Retry instead of Unresolved; the resolver loop already stops when a round makes no progress, so it can't spin.
