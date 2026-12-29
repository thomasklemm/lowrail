# RDX13: constants below a dynamic path (2026-12-29)

Main b5f102a2 against the fix, Ruby 4.0.9, debug builds. Source files: fork branch `dynamic-constant-path-parents`.

* `probe.rs`, `probe.diff`: 34 inputs through both indexing backends (append the test to `ruby_indexer_tests.rs`).
  The backends agree on every input before and after. Every two-level form changes to what the one-level form
  (`probe-one-level.txt`) already does on main; paths without a dynamic root don't change.
* `corpus.rb`, `corpus.diff`: the 20 census apps without gems. 17 don't change. Discourse, Lago and Mastodon lose
  references below `described_class::` and similar roots. Six of those had resolved, all wrongly, e.g. Lago's
  `described_class::Sources::BillingSegment` to the `BillingSegment` model. No declaration and no dead-code candidate
  changes. Calls on such a path report the dynamic constant twice, as one-level paths do.
* `delta.rs`, `delta.diff`: 24 inputs inside `class Host`, main against head 7e11d475 (append the test to
  `resolution_tests.rs`). The first version, ea4a3f2a, let `factory::S::Gone.private_constant :X` and `.alias_method`
  act on `Host`, and lost the block of `factory::S::Seg = Class.new { ... }`. Main already does both for one-level paths.
  The head fixes both depths, and both backends agree. The corpus output is the same as for ea4a3f2a.

## Not done: keep the bodies of classes below a dynamic path

`dynamic-class-bodies.patch` indexes `class foo::Bar` and `class foo::Bar::Baz` as anonymous classes, like `Class.new`
without a constant, so their methods, constants and references stay in the index under no wrong name. A five-input
probe shows that in both backends. It is left out of RDX13 because upstream's `index_class_with_dynamic_names` and
`index_module_with_dynamic_names` require that nothing is defined, and because the form is not used: a line search over
the census corpus and the gem sources finds about 14,000 `class`/`module` lines with a qualified name and none with a
dynamic root, except RuboCop's documentation comment. Without RDX1 these classes would also be dead-code candidates.
Offer it if a maintainer objects to the lost bodies.
