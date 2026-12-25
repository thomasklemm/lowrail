---
id: MOB1
repo: shioyama/mobility
kind: fix
area: Gemspec, tsort dependency (lib/mobility/plugin.rb)
reviewer:
branch:
head:
base: master
built_on:
tracker: []
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/ruby-4.1-compat-2026-12/gems]
impact: "No census app locks mobility. On Ruby 4.1 tsort is a bundled gem; mobility 1.3.2 requires it without declaring it, so outside Rails its suite has 59 LoadErrors (194 examples pass on 4.0.10). Rails apps are unaffected: railties 7.1.6, 7.2.3.1, 8.0.3+ and 8.1 declare tsort."
rank:
risky: false
state: held
pr:
note: "2026-12-25 held, no branch built: niche reach under DECISIONS (no census app, Rails apps unaffected) and no release since 2025-01-25. The fix would be one gemspec line, spec.add_dependency \"tsort\". No issue or PR on tsort in shioyama/mobility, open or closed (searched 2026-12-25). CONTRIBUTING has no AI ban. Write-up: docs/upstream/ruby-4.1-gems-2026-12.md."
ownership: {date: 2026-12-25, checked: ["shioyama/mobility issues and PRs, open and closed, for tsort and Ruby 4.1"], hits: []}
passes: []
---

# Declare the tsort dependency

`Mobility::Plugin` requires `tsort`, which Ruby 4.1 ships as a bundled gem instead of a default gem, so under Bundler
it can't be loaded unless something else depends on it. This adds `tsort` to the gemspec.
