# RDX13: constants below a dynamic path (2026-12-29)

Main b5f102a2 against the fix, Ruby 4.0.9, debug builds. Source files: fork branch `dynamic-constant-path-parents`.

* `probe.rs`, `probe.diff`: 34 inputs through both indexing backends (append the test to `ruby_indexer_tests.rs`).
  The backends agree on every input before and after. Every two-level form changes to what the one-level form
  (`probe-one-level.txt`) already does on main; paths without a dynamic root don't change.
* `corpus.rb`, `corpus.diff`: the 20 census apps without gems. 17 don't change. Discourse, Lago and Mastodon lose
  references below `described_class::` and similar roots. Six of those had resolved, all wrongly, e.g. Lago's
  `described_class::Sources::BillingSegment` to the `BillingSegment` model. No declaration and no dead-code candidate
  changes. Calls on such a path report the dynamic constant twice, as one-level paths do.
