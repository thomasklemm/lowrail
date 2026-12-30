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
depends_on: [RDX13]
stacked_on: RDX13
alternative_of:
impact: "calls on and assignments from a dynamic constant path report it once instead of twice; cosmetic"
evidence: [bench/upstream/rubydex_census/rdx15]
rank: 3
risky: false
state: in-review
pr:
note: "Found by Neon on #1134; one-level paths report twice on main already. Two match arms per backend, using has_dynamic_root from RDX13, replace the scattered guards an earlier RDX7 version (6289fdbfe4) had. After the correctness fixes (coordinator, 2026-12-29). Thomas, 2026-12-30: open it once #1134 (RDX13) is merged, not before. Then rebase onto main, rerun the CI commands and get the reviews onto the new head. The branch is not pushed."
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template. CLA check on the PR"
ci: {head: "a009932a69", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test"], skipped: ["macOS and Windows: no such machine", "Ruby 3.3 and 3.4: ran on 4.0.9 only", "license check: not run"]}
ownership:
passes:
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "88352d8ef1", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; 2,015 inputs per backend, only the repeated diagnostics go. Offered shorter guards and a wording nit, both adopted verbatim in a009932a69"}
  - {reviewer: astra, orb: "T-01a2c3da-c2e3-767d-8bbe-b1e7a57062d6", head: "a009932a69", date: 2026-12-29, verdict: approve, open: "carried over: differs from 88352d8ef1 only by the reviewer's rdx15-small.patch, which it ran with identical probe output"}
  - {reviewer: skeptic, head: "a009932a69", date: 2026-12-30, verdict: approve, open: "Gemini 4 Neon; 120 inputs in both backends, no graph change. Follow-up outside this change: a constant assignment on the left of and/or is treated as a receiver, on main too"}
---

# Report a dynamic constant path once

Calls on dynamic constant paths and assignments from them can report the same diagnostic more than once.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///a.rb", "A = foo::Bar\n", "ruby")
graph.diagnostics.count # => 2, expected 1
```

Both indexers first tried to index the path as a constant, which reported it, and then visited it as an expression, which reported it again. Leave paths with a dynamic root to the visit.
