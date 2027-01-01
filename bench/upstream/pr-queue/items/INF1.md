---
id: INF1
repo: rails/rails
kind: fix
area: "Active Support, inflections"
reviewer: "byroot (merged 57922), Edouard-chin (author)"
branch: inf1-freeze-inflections-twice-2
head: "cffc03bc560ab4feb65639c13e990253ed0abf39"
base: main
built_on: "82796e90f6bffb2be9436c848da4833d9e648202"
introduced_by: 57922
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/inf1]
impact: "Unreleased 8.2 regression since 2026-07-01: booting a second Rails application in one process raises FrozenError. sentry-rails' suite boots an application per example: 762 of 817 examples fail on main, 14 on 8-1-stable, 42 on main with the fix (the rest are known gem-side changes). Apps rarely boot twice; suites of gems and engines do."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "cffc03bc560ab4feb65639c13e990253ed0abf39", ran: ["bundle exec rake test in activesupport, Ruby 4.1.0: 7291 runs, no failures", "railties test/application/active_support_railtie_test.rb", "bundle exec rubocop on the changed files", "sentry-rails' suite on the branch, one seed"], skipped: ["the rest of railties", "the other Ruby versions of the CI matrix"]}
state: superseded
pr:
note: "2027-01-01: superseded by rails/rails 61310 (MIbtehajNasar, merged by rafaelfranca 2026-12-31), the same early return in Uncountables#freeze. Nothing to open. 2026-12-31: the commit message named the causing PR by number; reworded on a new branch, same patch as 1bfd18c03d, whose branch is not to be used. Found by sentry-rails in the ecosystem round 3."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #57922","open PRs naming freeze that change activesupport/lib/active_support/inflector/inflections.rb"], hits: []}
passes:
  - {reviewer: thomas, head: "cffc03bc560ab4feb65639c13e990253ed0abf39", date: 2026-12-31, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new test with and without the fix on current main"}
  - {reviewer: astra, orb: "TU-035OGaRWxaA7la81NWREAb", head: "cffc03bc560ab4feb65639c13e990253ed0abf39", date: 2026-12-31, verdict: approve, open: "carried by coordinator from 1bfd18c03d: only the commit message changed"}
  - {reviewer: opus, orb: "TU-035OGbENNI0DG049xdA41Z", head: "cffc03bc560ab4feb65639c13e990253ed0abf39", date: 2026-12-31, verdict: approve, open: "carried by coordinator from 1bfd18c03d: only the commit message changed"}
  - {reviewer: astra, orb: "TU-035OGaRWxaA7la81NWREAb", head: "1bfd18c03de33a6ee52b03bb9092edaa1f9b9679", date: 2026-12-31, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035OGbENNI0DG049xdA41Z", head: "1bfd18c03de33a6ee52b03bb9092edaa1f9b9679", date: 2026-12-31, verdict: approve, open: "two text nits, adopted in the body"}
---

# Allow freezing the inflections twice

On main, booting a second application in the same process raises:

```
FrozenError: can't modify frozen ActiveSupport::Inflector::Inflections::Uncountables
```

Rails freezes the inflections after each boot since #57922, and `Uncountables#freeze` rebuilds its pattern on a frozen object. Test suites that boot several applications, such as [sentry-rails'](https://github.com/getsentry/sentry-ruby/blob/8c16d3ca866cc91a57d63d577b7a60cbf5ca2f3e/sentry-rails/spec/dummy/test_rails_app/config/applications/rails-latest.rb#L13-L16), fail on almost every test.

This makes freezing it again a no-op, as for other Ruby objects. Adding rules after the first boot still raises, as intended in #57922.

## For Thomas

What breaks: Rails now locks its list of plural and singular word rules once an app has started. Starting a second app in the same process tries to lock it again and fails. Test suites that start many apps, such as sentry-rails', fail almost completely on Rails main.

What changes: locking the list again does nothing.

Why it is safe: the first lock works as before, and the rules still can't be changed after the app has started.

The open question: Rails does not promise that several apps can start in one process, so a maintainer may see this as a test-only need. Freezing twice is harmless for every other Ruby object.
