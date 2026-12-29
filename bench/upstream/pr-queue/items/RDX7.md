---
id: RDX7
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, mixins
reviewer:
branch: index-dynamic-mixin-arguments
head: "d01b04bd0e"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on: RDX8
alternative_of:
impact: "constants and methods used inside non-constant mixin arguments (include Searchable[:title], include Rails.application.routes.url_helpers) get references; 34 such sites in the 17 census apps; on all 20 census apps RDX7 alone removes 4 dead-code false positives (Flow Shrine uploaders, Lobsters FullTextSearch) and adds none"
evidence: [bench/upstream/rubydex_census/census-2026-11-30.tar.gz, bench/upstream/rubydex_census/census-2026-11-30-20apps.tar.gz, bench/upstream/rubydex_census/main-vs-rdx7.txt, bench/upstream/rubydex_reviews/round2, bench/upstream/rubydex_reviews/round3, bench/upstream/rubydex_reviews/round4, bench/upstream/rubydex_reviews/round5, bench/upstream/rubydex_reviews/round6, bench/upstream/rubydex_reviews/round7]
rank: 2
risky: false
state: ready
pr: 1118
note: "2026-12-29: pushed d01b04bd0e: slim version without the duplicate-diagnostic guards, on the new RDX8; include foo::Bar.build now reports the dynamic constant twice, as a plain call does on main. The body edit on GitHub is still pending: the orb login gets HTTP 403 and GH_TOKEN is invalid. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Round 5: thermos-sol changes on 0ba558944f: a dynamic path as a constant alias value inside a mixin block (A = factory::Mixin, chained A = B = ...) duplicated the diagnostic through index_constant_alias_target. 6289fdbfe4 declines a dynamic path there (both backends, both fail the test when removed), and the receiver sentence drops 'twice' and names aliases. Needs round 6. Round 5 (in progress): Astra found the || guard untested (my earlier control removed && and || together); 0ba558944f adds include(self.class::Fred || Features) to the regression, test only, and each of the 9 guards per backend now fails it alone. Round 4: Astra approves c8088192e3; thermos-sol changes (the same duplicate through &&, ||, call &&=/||=/op= and multi-write call targets). d6e843fc5c adds the constant-path guard at those fallbacks in both backends; each guard fails the regression on its backend when removed. Needs round 5. Round 4 (in progress): Astra found 33a112685f removes only repeated diagnostics (24 of 504 receiver cases) with the corpus unchanged, but its two helper doc comments restated the predicate; c8088192e3 deletes them, nothing else. Round 3: changes (singleton_class wrapper). 33a112685f stops method_receiver from recursing through singleton_class onto a dynamic constant path (helper is_dynamic_constant_path, both backends), regression covers one and two wrappers. Needs round 4. Round 2 (2026-11-30): e546aa5310 is stacked on RDX8 and skips revisiting a constant-path receiver in both the default call visitor and index_method_reference_for_call (Astra's trial covered only the first; include self.class::M.new duplicated through the second), with one test asserting both; message and body replaced. Needs a round-3 pass. Found by the 2026-11-30 rubydex census (Lobsters FullTextSearch[:comment] reported dead). Dynamic superclasses already reference their receiver constant; this visits the whole mixin argument. Merge-tree clean with #1091, #837, #1088, #1102, #1074, RDX3, RDX4, RDX6, RDX8; conflicts only with #937 (already conflicts with main)."
ownership: {date: 2026-11-30, checked: ["open PRs naming index_references_inside_dynamic_mixin_arguments that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
passes:
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "457c05adda", date: 2026-11-30, verdict: changes, open: "include Module.new { include A::B } newly renamed to include Renamed (needs RDX8 first); include factory::Mixin.build emits two identical DynamicConstantReference diagnostics; fix shared receiver handling; body/message overlook self handling"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "457c05adda", date: 2026-11-30, verdict: changes, open: "duplicate DynamicConstantReference for include self.class::M.build in both backends, API and CLI; two-line trial fix passes all gates; narrow body/commit (extend self already works)"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "e546aa5310", date: 2026-11-30, verdict: changes, open: "include factory::Mixin.singleton_class.build still emits two identical DynamicConstantReference (three with two wrappers): method_receiver recurses through singleton_class, then the fallback revisits; body and commit approved; rename of Module.new { include A::B } keeps qualifiers"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "e546aa5310", date: 2026-11-30, verdict: changes, open: "same singleton_class repro, 18 of 504 receiver cases per backend; the helper guard itself checks out; body wording approved"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "c8088192e3", date: 2026-11-30, verdict: approve, open: "head and body; only the two doc comments differ from 33a112685f; 24/504 receiver cases lose only duplicate diagnostics, 306-case matrix and 1,441-file corpus unchanged; 417/1845 at seeds 11284, 34450, 31348 (our 1843 at seed 31348 not reproduced, cause unknown)"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "c8088192e3", date: 2026-11-30, verdict: changes, open: "singleton_class fix works; include(factory::Mixin && Features), ||, &&=, ||=, +=, multi-write targets still emit two identical DynamicConstantReference; body, message and comments approved; 1843 vs 1845 is MCP retry timing, not our change; corpus unchanged from e546aa5310"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "d6e843fc5c", date: 2026-11-30, verdict: nits, open: "runtime change and body approved; nit: the || guard is untested (removing it passes the suite); 900-case new-form matrix changes 176 cases only by removing 192 duplicate diagnostics; corpus identical; 0ba558944f adds the || case"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "0ba558944f", date: 2026-11-30, verdict: approve, open: "head and body; test-only versus d6e843fc5c; each backend OR guard now fails its own regression when removed alone; Rust gates pass"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "0ba558944f", date: 2026-11-30, verdict: changes, open: "receiver guards work; index_constant_alias_target still duplicates (A = factory::Mixin in a mixin block: 2, chained: 3+); cut 'which reported the same diagnostic twice' (singleton_class could report three); gates pass, corpus identical to d6e843fc5c"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "6289fdbfe4", date: 2026-11-30, verdict: approve, open: "head and body; 960 alias cases per backend change 220 only by removing 360 duplicate diagnostics; receiver, mixin and logical matrices, corpus and LSP unchanged; each alias guard fails its backend test when removed"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "6289fdbfe4", date: 2026-11-30, verdict: approve, open: "head, body, commit message and comments verbatim; no remaining probe-then-visit path after a full caller audit; 640 alias cases lose only duplicate diagnostics; 2196-file corpus identical to the prior head"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "d01b04bd0e", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; code, title, body and commit message"}
  - {reviewer: skeptic, orb: "T-01a2c1e5-bd75-7682-a34b-5b62f083e651", head: "d01b04bd0e", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "d01b04bd0e", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Index the expressions in dynamic mixin arguments

Stacked on #1116, which should merge first; only the last commit (`d01b04bd0e`) is new here.

`include Searchable[:title]` and `include Rails.application.routes.url_helpers` were reported as dynamic mixins without visiting the argument. Constants and methods used only there were missing from the index, so a module could look unused.

This visits the argument in both indexing backends and keeps the diagnostic. A constant path with a dynamic parent, such as `include foo::Bar`, is skipped because its reference was already attempted. As with any other call, `include foo::Bar.build` reports the dynamic constant reference twice.

## For Thomas

Repro: `module M; def self.[](*) = Module.new; end; class C; include M[:a]; end` leaves `M` with no references and reports it dead. The fix calls the normal visitor on the argument after the existing diagnostic, so `M`, `M.[]` and anything in its arguments or block are indexed like any other call.
