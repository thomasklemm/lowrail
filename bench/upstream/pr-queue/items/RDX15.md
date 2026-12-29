---
id: RDX15
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, diagnostics
reviewer:
thread: T-01a22bdb-9859-7379-ab61-73a7358cb1c9
branch: dynamic-path-single-diagnostic
head: "88352d8ef1"
base: main
built_on: "7e11d475ab"
tracker: []
depends_on: [RDX13]
stacked_on: RDX13
alternative_of:
impact: "calls on and assignments from a dynamic constant path report it once instead of twice; cosmetic"
evidence: [bench/upstream/rubydex_census/rdx15]
rank: 3
risky: false
state: in-review
pr:
note: "Found by Neon on #1134; one-level paths report twice on main already. Two match arms per backend, using has_dynamic_root from RDX13, replace the scattered guards an earlier RDX7 version (6289fdbfe4) had. After the correctness fixes (coordinator, 2026-12-29). Not reviewed, no OK from Thomas yet. The branch is not pushed."
ownership:
passes: []
---

# Report a dynamic constant path once

A call on a dynamic constant path and an assignment from one report the same diagnostic twice.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///a.rb", "A = foo::Bar\n", "ruby")
graph.diagnostics.count # => 2, expected 1
```

Both indexers first tried to index the path as a constant, which reported it, and then visited it as an expression, which reported it again. Leave paths with a dynamic root to the visit.
