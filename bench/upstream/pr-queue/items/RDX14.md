---
id: RDX14
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, RBS
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: rbs-class-aliases
head: "4cd12af598"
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
note: "Prepared 2026-12-29 (Thomas: prioritise yourself). Thomas, 2026-12-29 22:51 UTC: open right after the review approves, without waiting for a maintainer, an exception to the rubydex pacing rule. Found by the CRuby oracle. The Rust suite, clippy and fmt pass on 4cd12af598; the Ruby suite (417 runs) and the census ran on 193bd65973, the same code without one test assertion. Text conflict with #1091 (both take the same definition flag bit); clean with #1101, #1102, #1119, #1129, #837 and our other open PRs. The branch is not pushed yet."
ownership: {date: 2026-12-29, checked: ["no branch diff (gh api repos/Shopify/rubydex/compare/main...thomasklemm:rbs-class-aliases: gh: N)"], hits: []}
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "d2c6f8cbdd", date: 2026-12-29, verdict: changes, open: "GPT-6.3 Astra; two must-fixes. (1) An RBS alias that sorts before the app beats its own `Mutex = Custom` or `class Mutex`, a wrong target main doesn't give. (2) Reference and definition ranges in RBS cover too much, so a Ruby LSP rename breaks the RBS file. Its patch adopted verbatim in 4cd12af598, plus one assertion for the alias name range and a new body and commit message; delta round requested"}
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

Index both forms as constant aliases. When Ruby code also defines the name, resolve its definition first. Changing or removing that definition, or the alias, also updates the classes that inherit through the alias.

`ruby-rbs` locates each parent in a qualified name at the following `::`, so renaming `Thread` would have turned the alias above into `class Mutex = ThreadNewMutex`. The parents now get their own range.
