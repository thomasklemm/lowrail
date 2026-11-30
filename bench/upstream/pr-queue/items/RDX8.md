---
id: RDX8
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, reference locations
reviewer:
branch: constant-name-reference-ranges
head: "3409f8be7a"
base: main
built_on: "c7d71c99fc"
tracker: ["Shopify/rubydex#837"]
depends_on: []
stacked_on:
alternative_of:
impact: "qualified superclass and mixin references point at the constant's name like every other constant reference, so rename and other range edits in Ruby LSP stop rewriting the whole path (include A::B -> include Renamed)"
evidence: []
rank: 1
risky: false
state: built
pr:
note: "Found by thermos-sol and Astra while reviewing RDX3 round 1 (2026-11-30): RDX3 newly exposed the whole-path range at the top level, but owned mixins and superclasses have it on main. #837 (Morriar) passes the same mixin offset on as the mixin's location and merges cleanly with this; after both merge its mixin location would cover only the name, which its author may want to widen with its own offset. Merge-tree clean with #1091, #837, #1088, #1102, #1074, RDX3, RDX6, RDX7."
ownership: {date: 2026-11-30, checked: ["open PRs naming from_constant_name, resolving_qualified_superclass_and_mixin_references_at_the_constant_name that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/offset.rs, rust/rubydex/src/operation/ruby_builder.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#837 and what references it"], hits: ["tracker: Shopify/rubydex#837 (open): Expose mixin locations"]}
passes: []
---

# Point superclass and mixin references at the constant's name

In `class C < A::B` and `include A::B`, the reference to `A::B` spans the whole constant path, while other constant path references span only the name, `B`. Tools that edit references by range then replace too much: renaming `A::B` to `A::Renamed` with Ruby LSP turns `include A::B` into `include Renamed`.

This records superclass and mixin references at the constant's name, including the receiver of a call superclass like `A::B[1]`, in both indexing backends.

## For Thomas

The indexer records a reference's location in two ways: `index_constant_reference` uses the last name (`B`), but superclasses and mixins recorded their own references with the location of the whole node (`A::B`). A rename edits that range, so the qualifier was lost. The fix is one helper, `Offset::from_constant_name`, used at those three places in both backends.
