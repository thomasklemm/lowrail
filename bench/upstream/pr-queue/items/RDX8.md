---
id: RDX8
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, reference locations
reviewer:
branch: constant-name-reference-ranges
head: "3f1636013d"
base: main
built_on: "b5f102a2"
tracker: ["Shopify/rubydex#837"]
depends_on: []
stacked_on:
alternative_of:
impact: "qualified superclass and mixin references point at the constant's name like every other constant reference, so rename and other range edits in Ruby LSP stop rewriting the whole path (include A::B -> include Renamed)"
evidence: [bench/upstream/rubydex_reviews/round2, bench/upstream/rubydex_reviews/round3]
rank: 1
risky: false
state: ready
pr: 1116
note: "2026-12-29: pushed 3f1636013d: index_constant_name returns the name's offset with its ID, so include A::B = M gets the right range too. The body edit on GitHub is still pending: the orb login gets HTTP 403 and GH_TOKEN is invalid. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Body links back to #1113 and #1118 (2026-11-30). Opened as draft #1116 on 2026-11-30. DECISIONS asks for a back-link to the stacked PRs; the sentence \"#1113 (mixin references outside a class or module body) is stacked on this one.\" (plus RDX7 once it opens) was approved by both reviewers in round 4 and appended to #1116's body 2026-11-30. Round 3: both approve c4ab1357de and the body. Found by thermos-sol and Astra while reviewing RDX3 round 1 (2026-11-30): RDX3 newly exposed the whole-path range at the top level, but owned mixins and superclasses have it on main. Round 2: c4ab1357de takes both nits (pub(crate), doc) and Astra's commit wording; RDX3 and RDX7 stack on it. #837 (Morriar, e76db1e380) stores its own whole-call mixin offset, so RDX8 does not change Mixin#location; main+#837 fails to compile with or without RDX8 (Mixin size assertion 16 vs 24, from #837 against current main), and with that assertion adjusted both suites pass. Merge-tree clean with #1091, #837, #1088, #1102, #1074, RDX6."
ownership: {date: 2026-11-30, checked: ["open PRs naming from_constant_name, resolving_qualified_superclass_and_mixin_references_at_the_constant_name that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/offset.rs, rust/rubydex/src/operation/ruby_builder.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#837 and what references it"], hits: ["tracker: Shopify/rubydex#837 (open): Expose mixin locations"]}
passes:
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "3409f8be7a", date: 2026-11-30, verdict: approve, open: "code approved; optional nits pub(crate) and a doc matching the fallback; internal #837 note wrong; corpus 609 range starts narrowed, nothing else"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "3409f8be7a", date: 2026-11-30, verdict: changes, open: "text only: name and link Ruby LSP 0.27.0.beta5's Rubydex backend in body and commit; internal #837 note wrong; Rails corpus 875 range replacements only"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "c4ab1357de", date: 2026-11-30, verdict: approve, open: "nits taken; corpus 609 range starts narrowed only; body and commit approved"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "c4ab1357de", date: 2026-11-30, verdict: approve, open: "corpus and LSP outputs unchanged from 3409f8be7a; body approved"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "3f1636013d", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; code, title, body and commit message"}
  - {reviewer: skeptic, orb: "T-01a2c1e5-bd75-7682-a34b-5b62f083e651", head: "3f1636013d", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "3f1636013d", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Point superclass and mixin references at the constant's name

In `class C < A::B` and `include A::B`, the reference to `A::B` spans the whole path instead of just `B`. Renaming `A::B` to `A::Renamed` with [Ruby LSP 0.27.0.beta5's Rubydex backend](https://github.com/Shopify/ruby-lsp/blob/5caacd309f65925cda4665cbc825abf8c870b934/lib/ruby_lsp/requests/rename.rb#L130-L163) therefore turns `include A::B` into `include Renamed`.

This records superclass and mixin references at the constant's name, including the receiver of a call superclass like `A::B[1]`, in both indexing backends.

#1113 (mixin references outside a class or module body) and #1118 (the expressions in dynamic mixin arguments) are stacked on this one.

## For Thomas

The indexer records a reference's location in two ways: `index_constant_reference` uses the last name (`B`), but superclasses and mixins recorded their own references with the location of the whole node (`A::B`). A rename edits that range, so the qualifier was lost. The fix is one helper, `Offset::from_constant_name`, used at those three places in both backends.
