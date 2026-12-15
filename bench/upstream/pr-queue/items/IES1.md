---
id: IES1
repo: rails/rails
kind: perf
area: Active Support, IsolatedExecutionState.[]
reviewer:
branch:
head:
base: main
built_on: a3781b6721
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/ies1]
impact: "67 reads on census blog GET article. Even removing the whole state check projects to 0.037% interpreter and 0.013% YJIT on Ruby 4.0.10, inside this page's A/A."
rank: 40
risky: false
state: held
pr:
note: "2026-12-15: parked at pricing. The control breaks reads before the first write. Revisit only if a group of reads can go away together."
passes: []
---

# Price isolated execution state reads

[Pricing and caller counts](../../ies1/README.md). No branch built.
