---
id: RDX10
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: resolution, ancestors
reviewer:
branch: mixins-through-superclass
head: "8db7a42f79"
base: main
built_on: "c7d71c99fc"
tracker: ["Shopify/rubydex#1106"]
depends_on: []
stacked_on:
alternative_of:
impact: "two or more includes or prepends that a class reaches only through its superclass resolve instead of deadlocking each other, and a mixin is no longer answered by a later include or a top-level constant of the same name; on the census only sure changes: 16 Provider classes gain their ancestors, 125 unresolved references resolve, no resolved reference changes target"
evidence: [bench/upstream/rubydex_census/mixins, bench/upstream/rubydex_reviews/round9]
rank: 2
risky: false
state: held
pr:
note: "HELD 2026-11-30 after Astra round 9: a correct fix needs new model data, not a resolver-only change. (1) A reference target lives on its Name, so `include S` and a later read of `S` in the same scope share one target, while CRuby gives them different ones (P::S vs R::S); every resolver-only rule found is wrong somewhere. (2) `include S, R` is indexed as separate mixins with no call marker, so the same-call boundary is not representable. Options: A, a per-argument Name marker plus a call-group ID on Mixin (~150-250 lines, conflicts with #1091/#1074 in name.rs, ruby_indexer.rs, resolution.rs); B, targets on references (300+ lines, core model, conflicts with #1101/#1102); C, hold. Chosen C, revisit A on top of #1091. Base is also wrong for the include argument when a later include defines the same name. Branch 8db7a42f79 must not open; its differential results describe code that should not ship. Earlier: Fixes dai199's issue #1106 (open, no assignee, no comments, no PR as of 2026-11-30). Neither #1091 nor #1102 fixes it (new tests fail on both heads). Merge-tree clean with #1101, #1102, #1088, #1096, our open PRs and RDX9; conflicts in resolution.rs search_ancestors call sites with #1091, #1074, #1110 (each adds its own argument; they conflict with each other there too). Under #1101's reorder harness the two issue-shape tests need order_dependent(Full, AbsenceReadEarly) and the asymmetric one Kinds (a mixin-free control flips the same way, existing behaviour); whichever merges second adds them. Not fixed: include then prepend both found only through the superclass (p8) still deadlocks, as on main. Pacing: open only after #1119 has been out a while or gets a response; cap allows it (7 of 10)."
ownership: {date: 2026-11-30, checked: ["Shopify/rubydex#1106 comments and assignees", "gh search prs Shopify/rubydex 1106", "open PRs changing search_ancestors in rust/rubydex/src/resolution.rs"], hits: ["#1091, #1074, #1110 change search_ancestors call sites"]}
passes:
  - {reviewer: astra, orb: "T-01a22dd8-d03a-73eb-a3b7-797ed42228d3", head: "8db7a42f79", date: 2026-11-30, verdict: changes, open: "two regressions vs CRuby 4.0.9: (1) the skip keys on the shared NameId, so with P::S, R::S and `class A < P; include S; include R; def value = S; end` the method's S moves from R::S (base, correct) to P::S; separate mixin-occurrence lookup from ordinary Name lookup; (2) `include S, R` / `prepend S, R` with P::R::S picks P::R::S, but Ruby evaluates all arguments before inserting any: use the call boundary; comment second sentence narrates, drop; commit/PR claim other lookups unchanged, false; checks pass, all three tests fail on base, no panic (own declaration always in Partial chain)"}
  - {reviewer: thermos-sol, orb: "T-01a22dd8-bfff-756e-b16c-44733dfe15eb", head: "8db7a42f79", date: 2026-11-30, verdict: changes, open: "stopped early after hold; three CRuby-confirmed wrong targets: shared NameId moves a method's S from Later::S to Parent::S (Later::S marked dead); include/prepend S, R picks Parent::R::S; two prepends then include Later picks Later::S; checks pass"}
---

# Look up a mixin before the mixins added after it

When a class includes two modules that it can only reach through its superclass, neither include resolves, and the constants read through them stay unresolved too:

```ruby
class Base
  module Rate; end
  module Price; end
end

class Synth < Base
  include Rate
  include Price
end
```

Ruby gives `[Synth, Base::Price, Base::Rate, Base, ...]`. While both are unresolved, the lookup of each one stops at the other's entry in the partial ancestor chain, so the resolution loop gives up on both. Prepends run into the same cycle.

Ruby looks up a mixin's constant when the `include` or `prepend` runs, before the later mixins are added. The ancestor search now skips those later mixins when it looks up that mixin itself, which also keeps a later include or a top-level constant of the same name from being picked. Other lookups search the chain as before.

Fixes #1106
