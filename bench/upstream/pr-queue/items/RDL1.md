---
id: RDL1
repo: rails/rails
kind: fix
area: "CI flakiness (Active Record Ractor connection handling tests)"
reviewer: byroot
branch: ractor-deadline-tests
head: "a3f65a8c40685b67493b086afbc0c68e5992993a"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 59822
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "Two timing-dependent tests that turned one build red (Buildkite 140965, sqlite3:ractor on Ruby 4.1, on our HMT1 pull request). Tests only."
rank:
risky: false
state: merged
pr: 61166
note: "2026-12-29: cause read from the CI trace (deadline exceeded in the checkout) and reproduced by starting the Ractor 1.1 s late: the same two errors before, none after. 48 busy processes on 8 cores did not reproduce it in 4 runs. With the deadline no longer forwarded to the main Ractor, the old and the new tests fail alike. The three deadline tests take 0.05 s instead of 1 s. Pushed to the fork only."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #59822"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NJKjbUlq1HBfvFdwdln, head: "a3f65a8c40685b67493b086afbc0c68e5992993a", date: 2026-12-29, verdict: approve, open: "asked for an infinite deadline, withdrew it: clamp(nil) would hand Infinity to an adapter; wording adopted"}
  - {reviewer: thomas, head: "a3f65a8c40685b67493b086afbc0c68e5992993a", date: 2026-12-29, verdict: approve, open: "saw the cause, the commit link and what changes; asked to open it"}
  - {reviewer: neon, orb: TU-035NL5lI6kMNx89Sktjo8g, head: "a3f65a8c40685b67493b086afbc0c68e5992993a", date: 2026-12-29, verdict: approve, open: "after opening; mutations of the deadline forwarding and the commit check fail the tests; nothing to change"}
---

# Fix flaky worker deadline tests in RactorConnectionHandlingTest

`test_query_past_the_worker_deadline_raises` and `test_commit_past_the_worker_deadline_is_rolled_back` [failed in CI](https://buildkite.com/rails/rails/builds/140965).

Their one-second deadline starts before the worker Ractor does. On a slow machine it can expire during connection checkout, before the block that rescues the error. Delaying the start of the Ractor by 1.1 seconds reproduces both errors.

Set the deadline on the worker and close it just before the query or commit. The tests also no longer sleep for a second each.
