---
id: MOB1
repo: shioyama/mobility
kind: fix
area: Gemspec, tsort dependency (lib/mobility/plugin.rb)
reviewer:
branch: thomasklemm/declare-tsort
head: "2a2c4051f1fe86f91083761ee2d145e87b000109"
base: master
built_on: "337f32d30a61b97f3b3aa1c315e92ad0fa933c51"
tracker: []
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/mob1, bench/upstream/ruby-4.1-compat-2026-12/gems]
impact: "Ruby 4.1 bundles tsort. Mobility 1.3.2 fails to load unless another dependency declares it. No census app locks Mobility. Railties 7.1.6, 7.2.3.1, 8.0.3+ and 8.1 supply it."
contributing: "CONTRIBUTING asks for an issue with reproduction details for bugs, and bundle exec rspec for pure Ruby. No issue filed."
ci: {head: "2a2c4051f1fe86f91083761ee2d145e87b000109", ran: ["Ruby 4.1.0 bundle exec rspec, seed 63474: base 59 tsort LoadErrors, head 194 examples, 0 failures, 5 pending", "standalone Bundler probe on Ruby 4.0.7 and 4.1.0"], skipped: ["Ruby 3.2/3.3, ORM and database matrix"]}
rank:
risky: false
state: held
pr:
note: "Local branch only, preserved in bench/upstream/mob1/tsort.patch. No accessible fork (404) and no census caller. No release since January 2025."
ownership: {date: 2026-12-30, checked: ["shioyama/mobility issues and PRs for tsort"], hits: ["392 concerned plugin ordering in 2020"]}
passes:
  - {reviewer: opus, orb: TU-035NlZcYUkkIxIaUAh8CtF, head: "2a2c4051f1fe86f91083761ee2d145e87b000109", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified isolated loading and plugin use on Ruby 4.0.7 and 4.1.0."}
---

# Declare the tsort dependency

`Mobility::Plugin` requires `tsort`, which Ruby 4.1 ships as a bundled gem instead of a default gem, so under Bundler
it can't be loaded unless something else depends on it. This adds `tsort` to the gemspec.
