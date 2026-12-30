---
id: QRD1
repo: rails/rails
kind: fix
area: "CI flakiness (Active Record QueryIntentTest)"
reviewer: rafaelfranca
branch: query-intent-retry-deadline-test
head: "ef9289c73562153c23f3d993318f8ddfb7d32717"
base: main
built_on: "5a38d9417ec251b1d9af6f01de88e0cb7193674d"
introduced_by: "95e1f38564"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "Turned two builds red (140101 on main, 140973). Tests only."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; no CHANGELOG for test changes"
ci: {head: "ef9289c73562153c23f3d993318f8ddfb7d32717", ran: ["the file on sqlite3_mem, sqlite3_ractor and trilogy with MariaDB, Ruby 4.1.0: 18 runs each, no failures", "rubocop on the changed file"], skipped: ["the other Ruby versions of the CI matrix"]}
state: merged
pr: 61203
note: "2026-12-30: found by the second flaky-test survey. A 0.15 s stall in the first attempt reproduces the CI error before and passes after. Giving up after the backoff when the deadline has passed fails the new test."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #60315"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NdARfzdRcAdnxJz749Y, head: "ef9289c73562153c23f3d993318f8ddfb7d32717", date: 2026-12-30, verdict: approve, open: "reproduced the CI error with a 0.15 s stall; nothing to change"}
  - {reviewer: neon, orb: TU-035NdAW1okATdJSOJI3mOp, head: "ef9289c73562153c23f3d993318f8ddfb7d32717", date: 2026-12-30, verdict: approve, open: "nothing to change; suggests an extra assertion that the budget expired, not taken"}
  - {reviewer: thomas, head: "ef9289c73562153c23f3d993318f8ddfb7d32717", date: 2026-12-30, verdict: approve, open: "told us to follow our recommendation, which was to open it"}
---

# Fix flaky retry deadline test in `QueryIntentTest`

"a query error whose backoff crosses the retry deadline is still retried" sets a deadline of 0.1 seconds and sleeps past it in the backoff. When the first attempt itself takes longer than that, the deadline has passed before the backoff, so the query is rightly not retried and the test [fails with `LockWaitTimeout`](https://buildkite.com/rails/rails/builds/140101).

This expires the budget in the backoff instead of depending on the clock.

## For Thomas

What breaks: A test gives the database a tenth of a second for its first try. A busy machine sometimes needs longer.

What changes: The test sets the "time is up" signal itself at the right moment and no longer uses the clock.
