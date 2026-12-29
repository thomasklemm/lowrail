---
id: RDX13
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, constant paths
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: dynamic-constant-path-parents
head: "ea4a3f2a3e"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "a constant two or more levels below a dynamic root (factory::Thing::A) no longer resolves to an unrelated lexical or top-level A, so rename and find-references leave it alone"
evidence: [bench/upstream/rubydex_census/rdx13]
rank: 1
risky: false
state: in-review
pr:
note: "Thomas, 2026-12-29: open right after review, an exception to the rubydex pacing rule. Found by GPT-6.3 Astra while reviewing the open PRs; its patch, plus a test for the write, class and multi-assignment sites. Each of the six changed sites fails a test when reverted. Rust and Ruby suites, clippy and fmt pass. Text conflict with #1091 in both backends (it re-indents the same lines and keeps the bug); clean with #1074, #1088, #1101, #1102, #1110, #1121, #1127 and our open PRs."
ownership: {date: 2026-12-29, checked: ["open PRs naming index_constants_defined_below_dynamic_paths that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
passes: []
---

# Don't index a constant below a dynamic path as a lexical one

The last constant in a path with a dynamic root, such as `described_class::Sources::Segment`, is indexed as if it were just `Segment`. When an unrelated top-level `Segment` exists, the path counts as a reference to it, so renaming that class also rewrites this path. In the same way, `described_class::Sources::Segment = 1` defines `Segment` in the current scope.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///segment.rb", "class Segment; end\n", "ruby")
graph.index_source("file:///spec.rb", "build(described_class::Sources::Segment)\n", "ruby")
graph.resolve
graph["Segment"].references.count # => 1, expected 0
```

Indexing `described_class::Sources` returns nothing, and both indexing backends treated that as a path without a parent. This skips the whole path and keeps the dynamic constant diagnostic, as already happens for `described_class::Segment`. The same applies to definitions: like `class foo::Bar`, `class foo::Bar::Baz` and its body are no longer indexed.
