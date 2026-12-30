---
id: RDX13
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, constant paths
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: dynamic-constant-path-parents
head: "7e11d475ab"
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
state: ready
pr: 1134
note: "Thomas, 2026-12-29: open right after review, an exception to the rubydex pacing rule. Found by GPT-6.3 Astra while reviewing the open PRs; its patch, extended after its first review: private_constant, alias_method and Class.new/Module.new blocks on a dynamic path, one level or deeper. Each of the six new guards fails a test when removed; the ConstantPathWriteNode `?` in both backends has no test, but Astra showed it is reachable (`class Child < foo::S::A = C`, `include foo::S::A = N`) and right. Rust and Ruby suites, clippy and fmt pass on 7e11d475ab. Text conflict with #1091 in both backends (it re-indents the same lines and keeps the bug); clean with #1074, #1088, #1101, #1102, #1110, #1121, #1127 and our open PRs."
ownership: {date: 2026-12-29, checked: ["open PRs naming index_constants_defined_below_dynamic_paths that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "ea4a3f2a3e", date: 2026-12-29, verdict: changes, open: "GPT-6.3 Astra; two must-fixes, both reproduced: visibility and alias calls on a dynamic receiver apply to self, Class.new and Module.new blocks assigned to a dynamic path are lost. Fixed in 7e11d475ab, smaller than its patch, delta round requested"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "7e11d475ab", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra at thermos depth; code, title, body and commit message, no must-fix. 350 inputs on both pins and backends, Ruby LSP 0.27.0.beta5 rename run on both. Nits not taken: a superclass test for the write arm; the dynamic constant diagnostic is reported twice for `.new` calls and alias values, as one-level paths do on main"}
  - {reviewer: skeptic, orb: "T-01a19978-214a-7547-8319-0117b72a0dc7", head: "7e11d475ab", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon, run by the coordinator after the PR opened; no blockers. Three non-blocking findings checked in rdx13/diagnostics.txt: only the doubled dynamic constant diagnostic comes from this change, and one-level paths have it on main; left for a separate fix"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "7e11d475ab", date: 2026-12-29, verdict: approve, open: "2026-12-29 21:56 UTC in the owning thread: open RDX13 as a PR right after the review"}
---

# Don't index a constant below a dynamic path as a lexical one

Rubydex indexes `described_class::Sources::Segment` as a bare `Segment`. If an unrelated top-level `Segment` exists, the path counts as a reference to it, so [renaming it with Ruby LSP 0.27.0.beta5's Rubydex backend](https://github.com/Shopify/ruby-lsp/blob/5caacd309f65925cda4665cbc825abf8c870b934/lib/ruby_lsp/requests/rename.rb#L157-L163) can rewrite this path too. In the same way, `described_class::Sources::Segment = 1` defines `Segment` in the current scope.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///segment.rb", "class Segment; end\n", "ruby")
graph.index_source("file:///spec.rb", "build(described_class::Sources::Segment)\n", "ruby")
graph.resolve
graph["Segment"].references.count # => 1, expected 0
```

Both indexers treated a parent they couldn't index as no parent. This skips the whole path and keeps the dynamic constant diagnostic, as already happens for `described_class::Segment`. `private_constant` and `alias_method` calls on a skipped path no longer apply to `self`.

Like `class foo::Bar`, `class foo::Bar::Baz` and its body are no longer indexed. A `Class.new` or `Module.new` block assigned to a dynamic path is indexed as an anonymous class or module, so its constants still belong to the surrounding scope.

#1137 (reporting a dynamic constant path once) is stacked on this one.
