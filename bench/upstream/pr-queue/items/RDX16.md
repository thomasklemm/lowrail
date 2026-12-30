---
id: RDX16
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: incremental updates
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: string-ref-counts
head: "4470182dc6"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "deleting or editing a file with extend self, Foo ||= 1, alias_method, module_function or RBS self? no longer aborts the process when another file uses the same name"
evidence: [bench/upstream/rubydex_census/edits]
rank: 1
risky: false
state: ready
pr: 1136
note: "Small text conflicts in the two Ruby backends with #1134 (and #1137) and #1116 (and #1113, #1118); whichever merges second is rebased. Found 2026-12-30 by random edit sequences (Thomas: start that test). A method or constant name was counted once and released twice; Astra found the constant half while reviewing e2a68c47a7. Thomas, 2026-12-30 08:19 UTC: set the order yourself, RDX15 can open too."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "4470182dc6", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership: {date: 2026-12-30, checked: ["open PRs naming retain_name, register_singleton_instance_method, visit_method_definition_node, deleting_document_keeps_names_used_by_others that change rust/rubydex/src/indexing/local_graph.rs, rust/rubydex/src/indexing/rbs_indexer.rs, rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/model/graph.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "e2a68c47a7", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; unused import fails clippy. Found the same miscount for constant names (extend self, A ||= 1), fixed in the next head"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "4470182dc6", date: 2026-12-30, verdict: approve, open: "GPT-6.3 Astra; head and text, 695 inputs per backend, no new overcount or undercount. Keep one PR"}
  - {reviewer: skeptic, head: "4470182dc6", date: 2026-12-30, verdict: approve, open: "Gemini 4 Neon; matrix of forms in both backends and RBS. Notes, not adopted: existing leaks (parameter names, private_constant targets) and a DefinitionId collision for top-level module_function with def, both on main"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "4470182dc6", date: 2026-12-30, verdict: approve, open: "asked whether to open it; he answered to prioritise ourselves and that RDX15 can open too"}
---

# Count every use of a name in a document

Deleting or editing a document can make the next `resolve` abort the process, if the document contains `extend self`, `Foo ||= 1`, `alias_method`, `module_function` or RBS `def self?.foo` and another document uses the same name.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", "module Foo\n  extend self\nend\n", "ruby")
graph.index_source("file:///bar.rb", "Foo.bar\n", "ruby")
graph.resolve

graph.delete_document("file:///foo.rb")
graph.resolve # panics: called `Option::unwrap()` on a `None` value
```

Each of these forms uses a constant or method name twice, for example `extend self` in the module definition and in the mixin reference, but the indexers counted it once. Deleting the document released the name twice, which removed it while the other document still needed it. Count both uses.
