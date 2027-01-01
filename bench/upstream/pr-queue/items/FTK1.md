---
id: FTK1
repo: rails/rails
kind: fix
area: "Active Support ForkTracker"
reviewer: byroot
branch: fork-tracker-skip-unregistered-callbacks
head: "c25e9c9c0dac6a267078961e41c89841f8653ccf"
base: main
built_on: "b5516ad574"
introduced_by: "60546a0c23"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "Fits two red builds on Ruby 3.4 (138669 and 141154, the second on our own AJC1). In an app a forked child could miss a callback, but only if a file checker whose listener is stopped or missing is finalized during the loop."
rank: 14
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; no CHANGELOG for a fix this small"
ci: {head: "c25e9c9c0dac6a267078961e41c89841f8653ccf", ran: ["fork_tracker_test.rb on Ruby 4.1.0 and 3.4.13: 9 runs, 0 failures; one new test fails with the parent's loop, the other with a plain copy, on both", "145 other Active Support test files on 4.1.0, one process each: 0 failures; event_reporter_assertions_test.rb does not load alone, on main either", "rubocop on the changed files"], skipped: ["the Redis and Memcached tests", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61353
note: "2026-12-30: found while looking into AJC1's red CI. The first head 8b7918e9d8 looped over a plain copy; Astra and Opus both showed that it called callbacks of finalized checkers, which then started listeners nothing stops. Approved by Thomas, waits for a Rails slot behind FP6."
ownership: {date: 2026-12-30, checked: ["PRs and issues mentioning ForkTracker"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NoDhcE3oTRhcCpFOG8t, head: "c25e9c9c0dac6a267078961e41c89841f8653ccf", date: 2026-12-30, verdict: approve, open: "finalized checkers no longer start a listener and the last callback still runs, on both Rubies"}
  - {reviewer: opus, orb: TU-035NoDkBPTJteP3X4Gy5Rx, head: "c25e9c9c0dac6a267078961e41c89841f8653ccf", date: 2026-12-30, verdict: approve, open: "a callback added during the loop now waits for the next fork; no Rails code does that"}
  - {reviewer: thomas, head: "c25e9c9c0dac6a267078961e41c89841f8653ccf", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to go ahead"}
---

# Don't skip a fork callback when an earlier one is unregistered

`ForkTracker` iterates over its callbacks in the forked child. When the current callback or an earlier one is unregistered during that loop, the rest move up and the next one is skipped.

`EventedFileUpdateChecker` unregisters its callback in a finalizer, which can run in the child during the loop. If that skips the callback of a `ForkTrackerTest` test, the test fails with

```
Expected: "forked"
  Actual: ""
```

Iterate over a copy instead, and still don't call callbacks that were unregistered in the meantime.

## For Thomas

What breaks: After a fork, Rails runs a list of clean-up steps in the new process. If a step is removed from the list at that moment, the next step is skipped. We saw it as a test that failed twice on Rails' CI.

What changes: Rails goes through a copy of the list, so no step is skipped. Steps that were removed still don't run.
