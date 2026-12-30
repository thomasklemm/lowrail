---
id: AMS1
repo: rails-api/active_model_serializers
kind: perf
area: ActiveModel::Serializer#initialize
reviewer:
thread: T-01a2c68a-5ee2-7185-82f3-a9c06592128c
branch: thomasklemm/scope-name-without-singleton
head: "bfe662e4df5a151b37aa894198f3bfb184ce05ae"
base: 0-10-stable
built_on: "6934c8bd"
introduced_by: 1661
depends_on: []
stacked_on:
alternative_of:
ci: {head: "bfe662e4df5a151b37aa894198f3bfb184ce05ae", ran: ["RAILS_VERSION=8.1 bundle exec rake test (Ruby 4.1.0)", "rubocop 1.56.4 --config .rubocop_v1.yml"], skipped: ["other Rails and Ruby versions of the matrix: not run"]}
contributing: "CONTRIBUTING: tests, CHANGELOG entry, squashed commit, the suite on the supported Rubies, VERSION untouched. PR template with Purpose, Changes, Caveats, Related GitHub issues, Additional helpful information. No CLA. Neither mentions AI."
impact: "Mastodon public timeline, wall, two runs: YJIT -11.3% / -13.5%, ZJIT -8.3% / -8.7%, interpreter -6.4%; mix of 14 operations YJIT -2.3% / -4.7%, ZJIT -2.0% / -1.5% (A/A at most 1.0%). Interpreter Callgrind on the timeline -3.53% instructions (A/A 0.36%), -8.05% objects. Per serializer -28% interpreter, -45% YJIT, -48% ZJIT instructions. Cost: +9% to +10% per serializer without a scope_name."
evidence: [bench/upstream/runtime_classes/timing-20261230.tar.xz, bench/upstream/runtime_classes/callgrind-20261230.tar.xz, bench/upstream/runtime_classes/percall-20261230.tar.xz, bench/upstream/runtime_classes/events-20261230.tar.xz, bench/upstream/runtime_classes/ams.patch, bench/upstream/runtime_classes/ams_probe.rb]
rank:
risky: true
state: held
pr:
note: "Local branch only, not pushed. Held for Thomas: the scope loses to a module extended onto a built serializer, so the maintainers must want the narrower contract. No PR or issue found for the cost. Before opening: a review of the current head, the Ruby and Rails matrix, wall time on a1.xxlarge, Ruby master. Mastodon takes no AI contributions; this targets the gem only. Record: docs/upstream/runtime-classes.md."
passes:
  - {reviewer: astra, orb: T-01a2c68a-5ee2-7185-82f3-a9c06592128c, head: "16d55bbed236ccf0cbf6238ed764b692b599167e", date: 2026-12-30, verdict: changes, open: "A module extended onto a serializer after it was built wins over the scope: with a nil scope and attribute(:secret, if: :current_user), base omits the attribute and the head shows it when the module forwards current_user to the model. No singleton-free version keeps that order. Adopted in bfe662e4: history (1661, not 1675), commit message, body and caveats. Not adopted: the reviewer would drop the change unless the maintainers accept the narrower contract. Readability L2."}
---

# Avoid a singleton class for the usual serializer scope

#### Purpose

Controllers default `scope_name` to `:current_user`. Unless the serializer already responds to that name, it defines the method on itself. That creates a singleton class per instance, so Ruby's method cache at a call site can't be reused for the next serializer. Mastodon's public timeline builds 360 such serializers.

| Instructions on Ruby 4.1 with YJIT | Before | After |
| --- | ---: | ---: |
| Scope not read | 93,600 | 51,891 |
| Scope read once | 102,025 | 55,131 |
| No `scope_name` | 42,733 | 46,987 |

#### Changes

A serializer now answers its scope name in `method_missing`. A class with a private or protected method of that name, or with its own `method_missing`, still gets the singleton method, so the scope wins there as before.

#### Caveats

A serializer without a `scope_name` gets slower, as the last row shows. Methods added to a serializer after it was built can now override the scope. If `respond_to_missing?` hides the scope name, direct calls still work, but attribute serialization reads the model instead.

#### Related GitHub issues

#1661 moved the scope method from the serializer class to each instance.
