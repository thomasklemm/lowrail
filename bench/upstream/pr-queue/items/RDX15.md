---
id: RDX15
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, diagnostics
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: dynamic-path-single-diagnostic
head: "a009932a69"
base: main
built_on: "7e11d475ab"
tracker: []
depends_on: []
stacked_on: RDX13
alternative_of:
impact: "calls on and assignments from a dynamic constant path report it once instead of twice; cosmetic"
evidence: [bench/upstream/rubydex_census/rdx15]
rank: 3
risky: false
state: ready
pr: 1137
note: "Found by Neon on #1134; one-level paths report twice on main already. Two match arms per backend, using has_dynamic_root from RDX13, replace the scattered guards an earlier RDX7 version (6289fdbfe4) had. After the correctness fixes (coordinator, 2026-12-29). Thomas, 2026-12-30: first only after #1134 (RDX13) merges, then at 08:19 UTC that it can open now. It opens stacked; once #1134 merges, rebase to its own commit."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "a009932a69", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership: {date: 2026-12-30, checked: ["open PRs naming has_dynamic_root, index_constant_alias_target, visit_constant_path_write_node, index_constants_defined_below_dynamic_paths, dynamic_paths_are_reported_once, graph_test, constructor_blocks_assigned_below_dynamic_paths_keep_their_lexical_scope that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs, rust/rubydex/src/resolution_tests.rs"], hits: []}
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "88352d8ef1", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; 2,015 inputs per backend, only the repeated diagnostics go. Offered shorter guards and a wording nit, both adopted verbatim in a009932a69"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "a009932a69", date: 2026-12-29, verdict: approve, open: "carried over: differs from 88352d8ef1 only by the reviewer's rdx15-small.patch, which it ran with identical probe output"}
  - {reviewer: skeptic, head: "a009932a69", date: 2026-12-30, verdict: approve, open: "Gemini 4 Neon; 120 inputs in both backends, no graph change. Follow-up outside this change: a constant assignment on the left of and/or is treated as a receiver, on main too"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "a009932a69", date: 2026-12-30, verdict: approve, open: "RDX15 can already be opened"}
---

# Report a dynamic constant path once

Stacked on #1134, which should merge first; only the last commit (`a009932a69`) is new here.

Calls on dynamic constant paths and assignments from them can report the same diagnostic more than once.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///a.rb", "A = foo::Bar\n", "ruby")
graph.diagnostics.count # => 2, expected 1
```

Both indexers first tried to index the path as a constant, which reported it, and then visited it as an expression, which reported it again. Leave paths with a dynamic root to the visit.
