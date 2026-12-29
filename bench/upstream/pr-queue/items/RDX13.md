---
id: RDX13
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, constant paths
reviewer:
branch: dynamic-constant-path-parents
head: "64cc81e313"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "a constant two or more levels below a dynamic root (factory::Thing::A) no longer resolves to an unrelated lexical or top-level A, so rename and find-references leave it alone"
evidence: []
rank: 1
risky: false
state: held
pr:
note: "HELD 2026-12-29 by the rubydex pacing rule: no new PR while none of ours has a maintainer response. Next in line, ahead of the included-constant issue. Found by GPT-6.3 Astra while reviewing the open PRs; its patch. Main c7d71c9 and b5f102a2 resolve the wrong A for the bare path, handler.call(...), an owned include and a plain .build. RDX2, RDX3 and RDX7 let more code reach the same bug, so they don't wait for it (Astra agrees). The changed test fails in both backends without the fix; Rust suite, clippy and fmt pass. Not reviewed by a second model; rerun script/ownership before opening."
passes: []
---

# Don't resolve a constant below a dynamic path lexically

`factory::Thing::A` has a dynamic root, so indexing `factory::Thing` fails. That failure was treated as having no parent, which turned the final `A` into a lexical lookup. With an unrelated top-level `module A`, the path counts as a reference to it, and renaming that module rewrites this path too.

This skips the whole path instead, as already happens for `factory::A`.
