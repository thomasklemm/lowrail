---
id: RDX18
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: incremental updates
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: recreate-extended-singletons
head: "03c58cd1f1"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "editing a module no longer removes the singleton class of the classes that extend it"
evidence: [bench/upstream/rubydex_census/edits, bench/upstream/rubydex_reviews/wrapup-2027-01-02]
rank: 3
risky: false
state: held
pr:
note: "HELD 2026-12-30, reviewed and working, but rare: editing each file that defines an extended module loses one singleton class in 16 census apps, an anonymous one in chatwoot (lost18.rb). Other calls usually create the singleton again. Not worth another PR while eleven are open without a response. The useful part of RDX17, found in its review 2026-12-30. Astra's code for creating the singleton again, plus entry instead of insert (Neon). No OK from Thomas to open yet. The branch is not pushed. The commit is kept in lowrail-data: commits.bundle in bench/upstream/rubydex_reviews/wrapup-2027-01-02, branch recreate-extended-singletons. A reopening file that adds an extend still misses it, as on main (RDX17)."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "03c58cd1f1", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership:
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "03c58cd1f1", date: 2026-12-30, verdict: approve, open: "GPT-6.3 Astra; head and text. Accepted limits: a stale extend and duplicate descendants through an alias, both on main without the module edit (limits18.rb)"}
  - {reviewer: skeptic, head: "03c58cd1f1", date: 2026-12-30, verdict: approve, open: "Gemini 4 Neon; 2,500 fuzzer seeds, no regression or new abort. Approved the text before its last paragraph was added"}
---

# Keep the singleton class when an extended module is edited

Editing a module that a class extends can remove the class's singleton class from the graph. The class then has no singleton ancestors, and the module no longer lists it as a descendant.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", "class Foo; extend Mixin; end\n", "ruby")
graph.index_source("file:///mixin.rb", "module Mixin; def x; end; end\n", "ruby")
graph.resolve

graph.index_source("file:///mixin.rb", "module Mixin; def y; end; end\n", "ruby")
graph.resolve
graph["Foo"].singleton_class # => nil, expected Foo::<Foo>
```

Invalidating the module removes the singleton classes that extend it. An `extend` creates its singleton class while the ancestors of the class are computed, but those were still cached. When a singleton class is removed, check whether its owner still has an `extend` that needs it, even if the owner's ancestors are cached.

Creating a singleton class no longer replaces an existing declaration with the same name, which would lose its members.

Not changed here: when another document reopens the class to add or remove an `extend`, an existing singleton class can still keep its old ancestors.
