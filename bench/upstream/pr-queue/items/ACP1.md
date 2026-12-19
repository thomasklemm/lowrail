---
id: ACP1
repo: rails/rails
kind: perf
area: Active Record, Arel::Collectors::Composite
reviewer: opus
branch: thomasklemm/arel-composite-flags
head: "7b0d638c7046c03695eaeb0ba39b8c3e9d4e0e0d"
base: main
built_on: "ea577ca7db825e3cd8182601eed7b7d83190bd05"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/acp1]
impact: "Ruby 4.0.10 interpreter: 0.44% fewer instructions in the CodeTriage job control, 0.005% A/A. The blog index projection is inside A/A."
rank: 40
risky: false
state: held
pr:
note: "One Opus review for the two assignments and private state boundary. Thomas, 2026-12-18: coordinator decided to park, no wall timing."
ownership: {date: 2026-12-16, checked: ["open PRs naming initialize that change activerecord/lib/arel/collectors/composite.rb"], hits: []}
passes:
  - {reviewer: opus, orb: T-01a27ff9-76c1-71ca-b47c-29a8184efbd0, head: "e0b27d94fc69f07fd13a8e3c96ddf7201b1958d1", date: 2026-12-16, verdict: changes, open: "Code exact, L0. Explain the reads in retryable=, disambiguate flags and use the branch A/A."}
  - {reviewer: opus, orb: T-01a27ff9-76c1-71ca-b47c-29a8184efbd0, head: "7b0d638c7046c03695eaeb0ba39b8c3e9d4e0e0d", date: 2026-12-16, verdict: approve}
---

# Initialize both flags on Arel's composite collector

Each SQL fragment goes through `Composite#<<`, which reads both collectors through the private `left` and `right` readers. `retryable=` reads them too, before it sets `@retryable`. By the time `<<` runs, `@retryable` exists, and on prepared queries `@preparable` as well, so the readers see a different object shape there and the interpreter pays for it on every fragment.

Initialize both flags to `nil` so the shape stays the same. `retryable` and `preparable` still return `nil` until they are set. Inspecting a new collector now shows both variables.

Interpreter instructions on Ruby 4.0.10 to replay the collector calls from six queries in one job, including 221 appends:

| | Before | After |
| --- | ---: | ---: |
| Collector calls | 606,350 | 557,865 |
