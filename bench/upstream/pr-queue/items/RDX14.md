---
id: RDX14
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, RBS
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: rbs-class-aliases-slim
head: "0a4f07ad6b"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "Mutex, Queue, SizedQueue, ConditionVariable and YAML get a declaration from RBS; references at 486 places in 15 of 20 census apps resolve"
evidence: [bench/upstream/rubydex_census/rdx14]
rank: 2
risky: false
state: ready
pr: 1135
note: "Found by the CRuby oracle. Thomas, 2026-12-29 22:51 UTC: open right after approval, without waiting for a maintainer. On 2026-12-30 he approved opening it with the precedence limits below. Two versions. The large one (branch rbs-class-aliases, 8357966666, 273 changed lines) let every Ruby definition win over an RBS alias, with about 85 lines in graph.rs; Neon found wrong results for unrelated classes, so it was dropped. The slim one (rbs-class-aliases-slim) leaves graph.rs alone and only sorts RBS aliases after Ruby definitions of the same depth. Limit: with a chained or qualified Ruby definition of the same name, or after edits, results can be wrong where main is right because main ignores RBS aliases; the PR body says so. The census has no such definition and 101,632 gem files have four, all for YAML (names.rb). Text conflict with #1091 (both take the same definition flag bit)."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "0a4f07ad6b", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership: {date: 2026-12-30, checked: ["open PRs naming index_constant_alias, visit_class_alias_node, visit_module_alias_node, index_class_and_module_alias_nodes, is_rbs_alias, rbs_class_and_module_aliases_resolve_to_their_targets, ruby_definitions_resolve_before_rbs_aliases, x that change rust/rubydex/src/indexing/rbs_indexer.rs, rust/rubydex/src/model/definitions.rs, rust/rubydex/src/resolution.rs, rust/rubydex/src/resolution_tests.rs"], hits: ["names x, changes its file (3 open PRs name it): Shopify/rubydex#1091 (PR, open, paracycle): Align constant resolution with CRuby"]}
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "d2c6f8cbdd", date: 2026-12-29, verdict: changes, open: "GPT-6.3 Astra; two must-fixes. (1) An RBS alias that sorts before the app beats its own `Mutex = Custom` or `class Mutex`, a wrong target main doesn't give. (2) Reference and definition ranges in RBS cover too much, so a Ruby LSP rename breaks the RBS file. Its patch adopted verbatim in 4cd12af598, plus one assertion for the alias name range and a new body and commit message; delta round requested"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "4cd12af598", date: 2026-12-29, verdict: changes, open: "two must-fixes: Mutex = Middle = Custom and Object::Mutex = Custom still lost to the RBS alias, and any alias edit requeued every descendant of its target; rdx14-delta.patch adopted verbatim in 98a3a07f08"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "98a3a07f08", date: 2026-12-29, verdict: changes, open: "one must-fix: private_constant and public_constant replaced the RBS alias with a plain constant; rdx14-visibility.patch adopted verbatim in 8357966666; everything else approved"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "8357966666", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; tree, title, body and commit message, no nits. 40 of 640 incremental steps still differ from a fresh graph, 34 of them restoring the alias target's own file"}
  - {reviewer: skeptic, head: "8357966666", date: 2026-12-29, verdict: changes, open: "Gemini 4 Neon; four blockers, five of its cases reproduced (precedence.rb). Worst: a Ruby override of an RBS module alias removes the singleton class of an unrelated class that extends the target. Version dropped"}
  - {reviewer: skeptic, head: "b95b6c87c9", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon; slim version. 14 cases against the same alias in Ruby: equal or better"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "b95b6c87c9", date: 2026-12-29, verdict: changes, open: "two must-fixes: Ruby LSP renames skip the RBS side without name_offset, and the body understated the limits. rdx14-slim-rename.patch and its wording adopted verbatim in 0a4f07ad6b; the precedence tradeoff is left to Thomas"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "0a4f07ad6b", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; head and text, nothing open. The precedence tradeoff is left to Thomas"}
  - {reviewer: skeptic, head: "0a4f07ad6b", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon; delta from b95b6c87c9 and the changed text. One note, not adopted: the C comment on name_location still says other definition types return nil"}
  - {reviewer: thomas, orb: "T-01a19978-214a-7547-8319-0117b72a0dc7", head: "0a4f07ad6b", date: 2026-12-30, verdict: approve, open: "relayed by the coordinating thread, 2026-12-30 06:26 UTC: open it, after hearing the special case (chain, class Object::Mutex, definition after the first resolve). RDX14 only"}
---

# Index RBS class and module aliases

The RBS indexer skips `class Mutex = Thread::Mutex` and `module YAML = Psych`. With only the RBS core and stdlib indexed, `Mutex`, `Queue`, `SizedQueue`, `ConditionVariable` and `YAML` have no declaration, so Ruby references to them stay unresolved.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///thread.rbs", "class Thread\n  class Mutex\n  end\nend\nclass Mutex = Thread::Mutex\n", "rbs")
graph.index_source("file:///job.rb", "LOCK = Mutex.new\n", "ruby")
graph.resolve
graph["Mutex"] # => nil, expected a constant alias to Thread::Mutex
```

Index both forms as constant aliases. On a fresh index, process Ruby definitions before RBS aliases at the same depth, regardless of file order.

Both definitions stay in the graph. A chained alias, a qualified definition such as `class Object::Mutex`, or a lookup such as `Mutex::VALUE` can still resolve through the RBS target. After edits, changing or deleting either definition can leave stale results. Ruby aliases have similar limits, depending on file order.

`ruby-rbs` 0.3 reports the following `::` as the range of each parent in a qualified name. Use the parent's own range so renaming `Thread` to `New` produces `New::Mutex`, not `ThreadNewMutex`.
