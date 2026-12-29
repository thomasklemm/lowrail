---
id: RDX3
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, mixins
reviewer: 
branch: mixin-references-outside-namespace
head: "9ed22edca4"
base: main
built_on: "b5f102a2"
tracker: ["Shopify/rubydex#1091", "Shopify/rubydex#837"]
depends_on: []
stacked_on: RDX8
alternative_of:
impact: "include/prepend/extend arguments outside a class body (top level, on_load and other blocks) become constant references, so those modules stop showing as dead code"
rank:
risky: false
state: ready
pr: 1113
note: "2026-12-29: pushed 9ed22edca4: unchanged commit on the new RDX8. The body edit on GitHub is still pending: the orb login gets HTTP 403 and GH_TOKEN is invalid. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Pushed d115a3794b to the PR branch, now stacked on #1116 (RDX8), with the approved body 2026-11-30. Round 3: both approve d115a3794b stacked on RDX8 and the body. Round 2 (2026-11-30): rebased onto RDX8 c4ab1357de as d115a3794b, message says 'the final constant in each argument'; the PR becomes stacked on RDX8's PR. Needs a round-3 pass. Round 1 (2026-11-30): changes. f819c605af drops the narration, shares the reference loop in both visitors and rewords the message; the whole-path range also exists for owned mixins and superclasses on main, so it is fixed separately as RDX8 (one concern). Needs a round-2 pass on f819c605af and the body. Opened 2026-11-30T09:10:18Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming index_mixins_outside_namespace_body_as_references that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs","Shopify/rubydex#1091 and what references it","Shopify/rubydex#837 and what references it"], hits: ["tracker: Shopify/rubydex#1091 (open): Align constant resolution with CRuby","tracker: Shopify/rubydex#837 (open): Expose mixin locations"]}
evidence: [bench/upstream/rubydex_reviews/round2, bench/upstream/rubydex_reviews/round3]
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "bd1537803b", date: 2026-11-30, verdict: changes, open: "qualified argument reference spans the whole path (rename gives include Renamed); delete two-line narration in both visitors; 'arguments entirely' false; share the reverse loop; no #1091 sentence"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "bd1537803b", date: 2026-11-30, verdict: changes, open: "same range finding with actual Ruby LSP rename; one Java ref added on the corpus"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "f819c605af", date: 2026-11-30, verdict: changes, open: "top-level include A::B newly renamed to include Renamed in Ruby LSP; land RDX8 first, then review the rebased head; say 'final constant in each argument'"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "f819c605af", date: 2026-11-30, verdict: changes, open: "same rename finding (also prepend ::A::M in an unowned block); RDX3+RDX8 fixes all nine rename fixtures; make RDX8 a prerequisite"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "d115a3794b", date: 2026-11-30, verdict: approve, open: "as stacked on RDX8; ownerless qualified rename keeps A:: in Ruby LSP beta5; corpus +2 constants -1 candidate; replace #1116 before posting"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "d115a3794b", date: 2026-11-30, verdict: approve, open: "matches the verified RDX3+RDX8 corpus and all nine rename cases; body approved with the real RDX8 number"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "9ed22edca4", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; code, title, body and commit message"}
  - {reviewer: skeptic, orb: "T-01a2c1e5-bd75-7682-a34b-5b62f083e651", head: "9ed22edca4", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "9ed22edca4", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Reference mixin arguments outside a class or module body

Stacked on #1116, which should merge first; only the last commit (`9ed22edca4`) is new here.

`include`, `prepend` and `extend` outside a class or module body omitted the reference to the final constant in each argument. For example, top-level `include Features::Logging` did not record the use of `Logging`, so a module used only this way could look unused.

This records those references whether or not the indexer has a namespace to attach the mixin to. Owned mixins, `extend self` and dynamic arguments keep their handling, and calls without an owner still add no ancestors.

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
