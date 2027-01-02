---
id: RDX17
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: incremental updates
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: singleton-ancestors-on-reopen
head: "e79f239746"
base: main
built_on: "4470182dc6"
tracker: []
depends_on: []
stacked_on: RDX16
alternative_of:
impact: "a class or module that is called somewhere gets an extend or superclass from another file in its singleton ancestors after an edit"
evidence: [bench/upstream/rubydex_census/edits, bench/upstream/rubydex_reviews/wrapup-2027-01-02]
rank: 2
risky: false
state: held
pr:
note: "HELD 2026-12-30 after six versions: each one fixed a reopening case and broke another edit that main gets right. The last, e79f239746, leaves a deleted superclass or mixin method on the subclass singleton and hides UndefinedMethodVisibilityTarget (held17.rb). A clean fix has to record why a singleton is invalidated and which members came from outside, which overlaps with Shopify/rubydex 776. The useful part is RDX18. History: found 2026-12-30 by random edit sequences. Three designs: 2f06ca54f3 removed and rebuilt the singleton (changed visibility after an unrelated edit), 98ca5af3d8 inferred a refresh from an empty detachment list (methods stayed on the old owner when an alias moved), fa088e4aa3 marked the refresh in the queue item but still removed singletons that descend from the reopened namespace (extend self), 88e8aa233b kept those too and left stale members and hid a visibility diagnostic, dropped. The lost methods come from the miscount RDX16 fixes, so 9b66376e31 was fa088e4aa3 on top of RDX16. 5400493438 also invalidated the class of a removed singleton, because editing an extended module dropped the singleton (on main too, livemixin17.rb); that reached unrelated classes (transitive17.rb), so e79f239746 only checks whether the class still has an extend. Accepted there: an empty singleton can be missing or left over; the other cases match main once the extend is indexed from the start (joint17.rb). Overlaps with Shopify/rubydex 776 (open since May, singleton cleanup), which fixes the Foo.new form but not def self.x. An empty singleton can stay after the sole extend is removed. Thomas, 2026-12-30 08:19 UTC, asked whether to open it after Neon approves: set the order yourself. The branch is not pushed. The commit is kept in lowrail-data: commits.bundle in bench/upstream/rubydex_reviews/wrapup-2027-01-02, branch singleton-ancestors-on-reopen."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "e79f239746", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership:
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "2f06ca54f3", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; rebuilding the singleton turns a redefined method private again and drops a singleton without definitions, 5,201 removals for 400 subclasses"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "98ca5af3d8", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; singleton methods stay on the old owner when an alias moves"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "fa088e4aa3", date: 2026-12-30, verdict: approve, open: "GPT-6.3 Astra; head and text. 2,816 reopen/delete comparisons: 808 differ on main, 282 on the head, none new or worse; 2,816 owner changes identical to main"}
  - {reviewer: skeptic, head: "fa088e4aa3", date: 2026-12-30, verdict: changes, open: "Gemini 4 Neon; reproduced (descendants17.rb): removing extend self drops the singleton class with its methods, and reopening an extended mixin rebuilds it. Its fix, 88e8aa233b, was dropped"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "88e8aa233b", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; a removed mixin method stays on the singleton and hides UndefinedMethodVisibilityTarget (stale17.rb)"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "9b66376e31", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; editing an extended module removes the singleton of the class, which loses a mixin the parent kept in that sequence"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "5400493438", date: 2026-12-30, verdict: changes, open: "GPT-6.3 Astra; invalidating the owner changes visibility two extends away and queues 15 times as many references for a module extended by 400 classes. Its patch and wording adopted verbatim in e79f239746"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "e79f239746", date: 2026-12-30, verdict: approve, open: "GPT-6.3 Astra; head and text, before Neon's findings"}
  - {reviewer: skeptic, head: "e79f239746", date: 2026-12-30, verdict: changes, open: "Gemini 4 Neon; four cases reproduced (held17.rb)"}
---

# Update singleton ancestors when a class is reopened

Stacked on #1136, which should merge first; only the last commit (`e79f239746`) is new here.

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

Editing a module that a class extends can also remove the class's singleton class:

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", "class Foo; extend Mixin; end\n", "ruby")
graph.index_source("file:///mixin.rb", "module Mixin; def x; end; end\n", "ruby")
graph.resolve

graph.index_source("file:///mixin.rb", "module Mixin; def y; end; end\n", "ruby")
graph.resolve
graph["Foo"].singleton_class # => nil, expected Foo::<Foo>
```

`invalidate_declaration` cleared the ancestors of `Foo` but not those of `Foo::<Foo>`. Refresh the singleton's ancestors too, without rebuilding methods just because the singleton has no definitions of its own. When a singleton class is removed, check whether its owner still has an `extend` that needs it, even if the owner's ancestors are cached.
