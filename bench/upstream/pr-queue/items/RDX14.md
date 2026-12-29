---
id: RDX14
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, RBS
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: rbs-class-aliases
head: "d2c6f8cbdd"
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
state: in-review
pr:
note: "Prepared 2026-12-29 (Thomas: prioritise yourself). Thomas, 2026-12-29 22:51 UTC: open right after the review approves, without waiting for a maintainer, an exception to the rubydex pacing rule. Found by the CRuby oracle. Rust and Ruby suites, clippy and fmt pass. Merges cleanly with #1091, #1101, #1102, #1129, #837 and our open PRs. The branch is not pushed yet."
ownership: {date: 2026-12-29, checked: ["no branch diff (gh api repos/Shopify/rubydex/compare/main...thomasklemm:rbs-class-aliases: gh: N)"], hits: []}
passes: []
---

# Index RBS class and module aliases

The RBS indexer skips `class Mutex = Thread::Mutex` and `module YAML = Psych`. With the RBS core and stdlib indexed, `Mutex`, `Queue`, `SizedQueue`, `ConditionVariable` and `YAML` therefore have no declaration, and references to them stay unresolved.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///thread.rbs", "class Thread\n  class Mutex\n  end\nend\nclass Mutex = Thread::Mutex\n", "rbs")
graph.index_source("file:///job.rb", "LOCK = Mutex.new\n", "ruby")
graph.resolve
graph["Mutex"] # => nil, expected a constant alias to Thread::Mutex
```

This indexes both forms as constant aliases, like `Mutex = Thread::Mutex` in Ruby.
