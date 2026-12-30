---
id: RDX17
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: incremental updates
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: singleton-ancestors-on-reopen
head: "fa088e4aa3"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "a class or module that is called somewhere gets an extend or superclass from another file in its singleton ancestors after an edit"
evidence: [bench/upstream/rubydex_census/edits]
rank: 2
risky: false
state: in-review
pr:
note: "Found 2026-12-30 by random edit sequences. Three designs: 2f06ca54f3 removed and rebuilt the singleton (changed visibility after an unrelated edit), 98ca5af3d8 inferred a refresh from an empty detachment list (methods stayed on the old owner when an alias moved), fa088e4aa3 marks the refresh in the queue item. Overlaps with Shopify/rubydex 776 (open since May, singleton cleanup), which fixes the Foo.new form but not def self.x. An empty singleton can stay after the sole extend is removed. No OK from Thomas to open yet. The branch is not pushed."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "fa088e4aa3", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership:
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "2f06ca54f3", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; rebuilding the singleton turns a redefined method private again and drops a singleton without definitions, 5,201 removals for 400 subclasses"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "98ca5af3d8", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; singleton methods stay on the old owner when an alias moves"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "fa088e4aa3", date: 2026-12-30, verdict: approve, open: "GPT-6.3 Astra; head and text. 2,816 reopen/delete comparisons: 808 differ on main, 282 on the head, none new or worse; 2,816 owner changes identical to main"}
---

# Update singleton ancestors when a class is reopened

When another document reopens a class or module that already has a singleton class, an `extend` or superclass it adds can be missing from the singleton's ancestors. If both documents were indexed together, removing the reopening one can leave the old ancestor in place.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///mixin.rb", "module Mixin; end\n", "ruby")
graph.index_source("file:///foo.rb", "class Foo; def self.x; end; end\n", "ruby")
graph.resolve

graph.index_source("file:///reopen.rb", "class Foo; extend Mixin; end\n", "ruby")
graph.resolve
graph["Foo"].singleton_class.ancestors.map(&:name).include?("Mixin") # => false, expected true
```

`invalidate_declaration` cleared the ancestors of `Foo` but not those of `Foo::<Foo>`. Refresh the singleton's ancestors too, without rebuilding methods just because the singleton has no definitions of its own.
