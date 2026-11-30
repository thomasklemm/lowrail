---
id: RDX4
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, constant paths
reviewer: 
branch: self-constant-paths
head: "eb0cdf943e"
base: main
built_on: "c7d71c99fc"
tracker: ["Shopify/rubydex#1091"]
depends_on: []
stacked_on:
alternative_of:
impact: "self::X and self.class::X resolve where self is statically known: go to definition, references and dead code for a common Ruby idiom"
rank:
risky: false
state: closed
pr: 1114
note: "Closed 2026-11-30 with Thomas's approval and one neutral line (unsound for subclasses; #1091 covers the direct class-body case). Round 1 (2026-11-30): both changes, not fixable by trimming. #1091 covers the safe direct-body cases. Recommendation to Thomas: close with one neutral line. Not closed yet (closing needs Thomas). Opened 2026-11-30T09:10:20Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming self_namespace_name_id, self_or_self_class, index_constant_paths_through_self_only_when_self_is_known, a, b, resolving_constant_paths_through_self, c, d that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#1091 and what references it"], hits: ["names a, changes its file (43 open PRs name it): Shopify/rubydex#1110 (PR, open, dai199): Don't resolve a constant path to a top-level constant through Object","names a, changes its file (43 open PRs name it): Shopify/rubydex#1113 (PR, open, thomasklemm): Reference mixin arguments outside a class or module body","names a, changes its file (43 open PRs name it): Shopify/rubydex#1100 (PR, open, dai199): Attach an embedded document ending right above a definition without asserting","names a, changes its file (43 open PRs name it): Shopify/rubydex#1102 (PR, open, vinistock): Resolve every definition in the convergence loop","names a, changes its file (43 open PRs name it): Shopify/rubydex#1101 (PR, open, vinistock): Check that resolution does not depend on the order of its units","names a, changes its file (43 open PRs name it): Shopify/rubydex#1091 (PR, open, paracycle): Align constant resolution with CRuby","names a, changes its file (43 open PRs name it): Shopify/rubydex#1088 (PR, open, efegokdemir): fix(resolution): resolve constants under implicit namespaces","names a, changes its file (43 open PRs name it): Shopify/rubydex#1096 (PR, open, efegokdemir): Re-resolve explicit receiver methods when lexical lookup changes","names a, changes its file (43 open PRs name it): Shopify/rubydex#1112 (PR, open, thomasklemm): Index arguments of the call shorthand foo.(arg)","names a, changes its file (43 open PRs name it): Shopify/rubydex#1086 (PR, open, RaphaelFakhri): Accept self receiver for method visibility calls","names a, changes its file (43 open PRs name it): Shopify/rubydex#1030 (PR, open, trippyogi): Prototype resolution-dependent DSL compiler boundary for #958","names a, changes its file (43 open PRs name it): Shopify/rubydex#1074 (PR, open, efegokdemir): fix(resolution): resolve namesake superclass references","names a, changes its file (43 open PRs name it): Shopify/rubydex#1064 (PR, open, marcoroth): Index ERB documents","names a, changes its file (43 open PRs name it): Shopify/rubydex#937 (PR, open, vinistock): Propagate singleton class creation to descendants","names a, changes its file (43 open PRs name it): Shopify/rubydex#999 (PR, open, EvanGruhlkey): Diagnose contradictory superclasses","names a, changes its file (43 open PRs name it): Shopify/rubydex#692 (PR, open, alexcrocha): Add local retroactive method visibility directives","names a, changes its file (43 open PRs name it): Shopify/rubydex#837 (PR, open, Morriar): Expose mixin locations","names a, changes its file (43 open PRs name it): Shopify/rubydex#860 (PR, open, amomchilov): Add more tests for superclass resolution behaviour"]}
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "eb0cdf943e", date: 2026-11-30, verdict: changes, open: "unsound: the defining class is not runtime self/self.class (inherited and overridden methods, refinements, rebinding blocks incl. Concern included and Struct.new blocks in Rails, default arguments); rename A::X changes B.value; drop helper ///; #1091 owns direct bodies; trimming to methods keeps the unsound cases"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "eb0cdf943e", date: 2026-11-30, verdict: changes, open: "same: false lexical targets and lost diagnostics in rebound blocks, Concern, refinements, nested singleton definitions; Struct block invents a wrong Rails constant owner; hold for an explicit approximation decision"}
---

# Resolve constant paths through self and self.class

`self::X` and `self.class::X` were reported as dynamic constant references and indexed nothing. Constants read through them had no references, which left them without go to definition and made them show up as dead code candidates.

Where `self` is statically known, the namespace is now used as the parent scope:

- `self` in a class or module body, in a `def self.` method, and in a method of `class << self` (the attached namespace)
- `self.class` in an instance method of a class

These stay dynamic, with the existing diagnostic: `self.class` in a module (it is the including class), `self` in an instance method, and `self` in a singleton class body.

Resolution walks the ancestors as it does for any other constant path. So a subclass that reads an inherited constant through `self.class::X` resolves to the superclass's constant. A subclass constant that overrides a superclass one and is only read polymorphically still has no static reference, which is expected.

Applied to both the indexer and the operation builder. On a Rails app with ~3,000 indexed files this removed 2 false dead code candidates, in the common `class << self; def run = self::PER_PAGE; end` pattern.

