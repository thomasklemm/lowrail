---
id: RDX7
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, mixins
reviewer:
branch: index-dynamic-mixin-arguments
head: "457c05adda"
base: main
built_on: "c7d71c99fc"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "constants and methods used inside non-constant mixin arguments (include Searchable[:title], include Rails.application.routes.url_helpers) get references; 34 such sites in the 17 census apps; on all 20 census apps RDX7 alone removes 4 dead-code false positives (Flow Shrine uploaders, Lobsters FullTextSearch) and adds none"
evidence: [bench/upstream/rubydex_census/census-2026-11-30.tar.gz, bench/upstream/rubydex_census/census-2026-11-30-20apps.tar.gz, bench/upstream/rubydex_census/main-vs-rdx7.txt]
rank: 2
risky: false
state: built
pr:
note: "Found by the 2026-11-30 rubydex census (Lobsters FullTextSearch[:comment] reported dead). Dynamic superclasses already reference their receiver constant; this visits the whole mixin argument. Merge-tree clean with #1091, #837, #1088, #1102, #1074, RDX3, RDX4, RDX6, RDX8; conflicts only with #937 (already conflicts with main)."
ownership: {date: 2026-11-30, checked: ["open PRs naming index_references_inside_dynamic_mixin_arguments that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
passes: []
---

# Index the expressions in dynamic mixin arguments

`include`, `prepend` and `extend` only index arguments that are constants. Any other argument, such as `include Searchable[:title]` or `include Rails.application.routes.url_helpers`, is reported as a dynamic mixin argument and then dropped, so the constants and methods it uses get no references. A module used only through such a call shows up as a dead code candidate.

This visits such an argument like any other expression, in both indexing backends, and keeps the diagnostic. A constant path with a dynamic parent, like `include foo::Bar`, is skipped because it was already reported.

## For Thomas

Repro: `module M; def self.[](*) = Module.new; end; class C; include M[:a]; end` leaves `M` with no references and reports it dead. The fix calls the normal visitor on the argument after the existing diagnostic, so `M`, `M.[]` and anything in its arguments or block are indexed like any other call.
