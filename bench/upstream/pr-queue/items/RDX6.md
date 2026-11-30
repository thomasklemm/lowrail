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
evidence: [bench/upstream/rubydex_census/census-2026-11-30.tar.gz, bench/upstream/rubydex_census/combined-vs-fix.txt]
rank: 1
risky: false
state: built
pr:
note: "Overlap checked 2026-11-30: #1088 head 145bbca and vinistock draft #1102 head (stacked on #1101, both idle since 2026-11-10, fixed-point resolution rework) fail the same test; merge-tree clean against #1091, #1088, #1101/#1102 and #1074, conflicts only with #937 (which conflicts with main already). Found by the 2026-11-30 rubydex census (docs/upstream/rubydex-census.md). Not covered by #1088 (its head 145bbca fails the same test). Open after thermos-sol and Astra approve head and body."
ownership: {date: 2026-11-30, checked: ["open PRs naming resolving_references_inside_a_compact_namespace_that_starts_as_a_todo that change rust/rubydex/src/resolution.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#1087 and what references it","Shopify/rubydex#1088 and what references it"], hits: ["tracker: Shopify/rubydex#1087 (open): Constant reference unresolved inside a class nested in its own superclass when the outer namespace is only implied by compact definitions","references Shopify/rubydex#1087: Shopify/rubydex#1088 (PR, open, efegokdemir): fix(resolution): resolve constants under implicit namespaces"]}
passes: []
---

# Retry lexical constant lookups while their scope is still a Todo

When a namespace is only defined compactly, as in `class A::B` with no `module A` anywhere, and another file defines `class A::B::C`, `A::B` starts as a Todo. A bare constant read inside `class A::B` can then be looked up before the Todo is promoted and the constant is declared. That lookup gives up for the rest of the resolution pass, so the reference is never recorded on the constant: find references misses it and `dead_code_candidates` lists the constant.

This retries such a lookup, as constant paths through a Todo already do. Rails apps hit it often, because Zeitwerk namespaces that come only from a directory have no `module` definition.

## For Thomas

Repro: `class A::B; X = 1; X; end` in one file and `class A::B::C; end` in another; `A::B::X` has no references and is reported dead. With `module A; end` anywhere it works. Found in Chatwoot (`Captain::Assistant::AUTO_RESOLVE_MODES` and 11 others). The fix: in `run_resolution`, when the lexical lookup fails and the enclosing namespace is still a Todo, return Retry instead of Unresolved; the resolver loop already stops when a round makes no progress, so it can't spin.
