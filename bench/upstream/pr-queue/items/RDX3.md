---
id: RDX3
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, mixins
reviewer: 
branch: mixin-references-outside-namespace
head: "f819c605af"
base: main
built_on: "c7d71c99fc"
tracker: ["Shopify/rubydex#1091", "Shopify/rubydex#837"]
depends_on: []
stacked_on:
alternative_of:
impact: "include/prepend/extend arguments outside a class body (top level, on_load and other blocks) become constant references, so those modules stop showing as dead code"
rank:
risky: false
state: ready
pr: 1113
note: "Round 1 (2026-11-30): changes. f819c605af drops the narration, shares the reference loop in both visitors and rewords the message; the whole-path range also exists for owned mixins and superclasses on main, so it is fixed separately as RDX8 (one concern). Needs a round-2 pass on f819c605af and the body. Opened 2026-11-30T09:10:18Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming index_mixins_outside_namespace_body_as_references that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs","Shopify/rubydex#1091 and what references it","Shopify/rubydex#837 and what references it"], hits: ["tracker: Shopify/rubydex#1091 (open): Align constant resolution with CRuby","tracker: Shopify/rubydex#837 (open): Expose mixin locations"]}
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "bd1537803b", date: 2026-11-30, verdict: changes, open: "qualified argument reference spans the whole path (rename gives include Renamed); delete two-line narration in both visitors; 'arguments entirely' false; share the reverse loop; no #1091 sentence"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "bd1537803b", date: 2026-11-30, verdict: changes, open: "same range finding with actual Ruby LSP rename; one Java ref added on the corpus"}
---

# Reference mixin arguments outside a class or module body

`include`, `prepend` and `extend` outside a class or module body, such as a top-level `include Features::Logging` or `ActiveSupport.on_load(:active_record) { include Auditing }`, recorded no reference to their constant argument. A module used only this way showed up as a dead code candidate.

This records that reference whether or not the indexer has a namespace to attach the mixin to. Owned mixins, `extend self` and dynamic arguments keep their handling, and calls without an owner still add no ancestors.

## For Thomas

Body as opened (replaced by the text above once both reviewers confirm it):

> `include`, `prepend` and `extend` outside a class or module body dropped their arguments entirely. Examples: top-level `include Foo`, and Rails hooks such as
>
> ```ruby
> ActiveSupport.on_load(:active_record_postgresqladapter) do
>   prepend ReadOnlyConnection
> end
> ```
>
> The receiving namespace is still unknown there, so no mixin is recorded, but the arguments are now constant references. Without them, the mixed-in module had no references and showed up as a dead code candidate. Applied to both the indexer and the operation builder.
>
> On a Rails app with ~3,000 indexed files this removed 2 false dead code candidates.
