---
id: FTK1
repo: rails/rails
kind: fix
area: "Active Support ForkTracker"
reviewer: byroot
branch: fork-tracker-unregister-during-callbacks
head: "8b7918e9d8761257e8430a7756000abeb6baf036"
base: main
built_on: "b5516ad574"
introduced_by: "60546a0c23"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "Fits two red builds on Ruby 3.4 (138669 and 141154, the second on our own AJC1). In an app a forked child could miss a callback, but only if a file checker without directories is collected during the loop."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; no CHANGELOG for a fix this small"
ci: {head: "8b7918e9d8761257e8430a7756000abeb6baf036", ran: ["fork_tracker_test.rb on Ruby 4.1.0 and 3.4.13: 8 runs, 0 failures; without the fix the new test fails on both"], skipped: ["the other Active Support tests", "the other Ruby versions of the CI matrix"]}
state: in-review
pr:
note: "2026-12-30: found while looking into AJC1's red CI. Astra and Opus are reviewing it. Not offered to Thomas yet."
ownership: {date: 2026-12-30, checked: ["PRs and issues mentioning ForkTracker"], hits: []}
passes: []
---

# Don't skip fork callbacks when one is unregistered meanwhile

`ForkTracker` iterates over its callbacks in the forked child. When a callback is unregistered during that loop, the ones behind it move up and the next one is skipped.

`EventedFileUpdateChecker` unregisters its callback in a finalizer, so a garbage collection in the child can do that at any time. When the skipped callback is the last one, `ForkTrackerTest` fails with

```
Expected: "forked"
  Actual: ""
```

Iterate over a copy of the list instead.

## For Thomas

What breaks: After a fork, Rails runs a list of clean-up steps in the new process. If a step is removed from the list at that moment, the next step is skipped. We saw it as a test that failed twice on Rails' CI.

What changes: Rails goes through a copy of the list, so no step is skipped.
