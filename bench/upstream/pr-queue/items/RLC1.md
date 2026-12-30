---
id: RLC1
repo: rails/rails
kind: fix
area: "Railties, application reloaders"
reviewer:
branch: reloaders-push
head: "e7630902abfa97f649cfc72e7614110790e91b9f"
base: main
built_on: "8fee28d687"
introduced_by: 57285
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/rlc1]
impact: "Unreleased 8.2 regression: apps with the flipflop gem (1.6 million downloads) raise NoMethodError on boot, reproduced with flipflop 2.8.0 in a minimal app."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "e7630902abfa97f649cfc72e7614110790e91b9f", ran: ["test/application/reloaders_collection_test.rb and multiple_applications_test.rb, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the full Railties suite", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61237
note: "2026-12-30, checked by the coordinator: the new test fails without the fix; maintained apps have flipflop in their lockfiles, among them alphagov/whitehall (Rails 8.1.4.1, flipflop 2.8.0) and samvera/hyku. Recommended to open. 2026-12-30: held for Thomas to decide on opening. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Earlier head 9ac240df6e made the collection an Array subclass, which let callers skip deactivate."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #57285","open PRs naming push that change railties/lib/rails/application/reloaders_collection.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "9ac240df6e", date: 2026-12-30, verdict: changes, open: "dup.clear unregisters the hook of a live reloader, and other Array methods skip deactivate; asked for push only, done in the next head"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "9ac240df6e", date: 2026-12-30, verdict: approve, open: "preferred push only"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "e7630902abfa97f649cfc72e7614110790e91b9f", date: 2026-12-30, verdict: approve, open: "no blockers; a frozen collection accepts push, as it accepts <<"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "e7630902abfa97f649cfc72e7614110790e91b9f", date: 2026-12-30, verdict: approve, open: "no blockers; flipflop boots; unshift stays missing, its only known callers are rails-dev-boost and copies"}
  - {reviewer: thomas, head: "e7630902abfa97f649cfc72e7614110790e91b9f", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; asked to open it"}
---

# Restore `Rails.application.reloaders.push`

`Rails.application.reloaders` was an Array until #57285 replaced it with a collection that has `<<` but not `push`. Apps with the [flipflop](https://github.com/voormedia/flipflop) gem, which [calls `push`](https://github.com/voormedia/flipflop/blob/master/lib/flipflop/engine.rb), don't boot:

```
NoMethodError: undefined method 'push' for an instance of Rails::Application::ReloadersCollection
```

Add `push`.

## For Thomas

What breaks: flipflop is a feature flag gem with 1.6 million downloads. An app that uses it stops at startup with an error on Rails main.

Why: Rails keeps a list of things to reload in development. In May that list became a small class of its own, and the method flipflop uses to add itself was left out.

What changes: the list gets that method back. The other methods of a normal Ruby list stay out on purpose, because some of them would skip the clean-up the new class was written for.

How likely people hit it: every app with this gem, on the first boot.
