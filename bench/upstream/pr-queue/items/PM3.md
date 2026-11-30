---
id: PM3
repo: rails/rails
kind: perf
area: Active Support, event reporter
reviewer: gmcgibbon (EventReporter::LogSubscriber, aebcb61520), amatsuda (consumes?, 81d95a3f74)
branch: thomasklemm/log-subscriber-logger-once
head: "5e9d73decadf6bb2fe1dcc74eabae847dc8720a0"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/pm3]
impact: LogSubscriber#consumes? −17% and EventReporter#emitting? −13% instructions per call; Action Controller asks emitting? twice per action
rank: 13
risky: false
state: built
pr: 59674
note: "2026-11-30 (Thomas via coordinator): reopen with better metrics; this replaces the earlier 'stays closed'. Rebased on main 8b77cc819b as 5e9d73deca: one test conflict with 632d2f4100 (log conditions), both tests kept; the lib change applies unchanged. Scope kept: the rest of the logged-request gate path is owned by open PRs (Rails::Rack::Logger and BroadcastLogger dispatch, the Started line), deliberate (event_methods' Ractor-local store) or unreachable from framework requests (ActiveSupport::LogSubscriber#silenced?); the EventReporter#emitting? double gate (RF2) is now unowned but needs a gate/notify redesign, its own item. Nothing from #58957 is used. Earlier: 2026-11-30 (Thomas): stays closed, decided on the logging-on evidence. 2026-11-30 (coordinator): not reopened. Logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7): log_level_satisfied? is 5% of a minimal request with logging at info but a census mean of 0.87% (0.34% at :fatal), it was closed once already, and the area sits next to linyiru's open #58957; put to Thomas with the recommendation not to reopen now. Earlier: parked idea: #59674 closed 2026-11-05 (Thomas), exact and reviewed but too small to move a whole request; not to be reopened as is. Branch kept"
ownership: {date: 2026-11-30, checked: ["open PRs naming emit, consumes?, log_level_satisfied? that change activesupport/lib/active_support/event_reporter/log_subscriber.rb"], hits: ["names emit, changes its file (49 open PRs name it): rails/rails#59717 (PR, open, sampokuokkanen): Skip capturing source_location for subscribers that don't read it"]}
passes:
  - {reviewer: sol, head: "cec8010a8b", date: 2026-11-05, verdict: changes, open: "first review: disclosure, arity, numbers, links; applied in the body"}
  - {reviewer: skeptic, head: "cec8010a8b", date: 2026-11-05, verdict: approve, open: ""}
  - {reviewer: sol, head: "cec8010a8b", date: 2026-11-05, verdict: changes, open: "20:09: snapshot untested, perf method not reproducible, 'on every request' overstated"}
  - {reviewer: skeptic, head: "b6bbf99a51", date: 2026-11-05, verdict: nits, open: "add an info-then-nil case, list both commands; applied in defa5dc860"}
  - {reviewer: skeptic, head: "defa5dc860", date: 2026-11-05, verdict: approve, open: ""}
  - {reviewer: sol, head: "defa5dc860", date: 2026-11-05, verdict: changes, open: "logger snapshot not exact; private helper arity breaks one-argument overrides; pin SHAs. Coordinator: snapshot accepted (disclosed), helper is private so the arity change stays and is stated; SHAs pinned (body only)"}
  - {reviewer: sol, head: "defa5dc860", date: 2026-11-05, verdict: approve, open: "optional: WARMUP and RUBY explicit in the commands; applied (body)"}
  - {reviewer: skeptic, head: "793a635e4b", date: 2026-11-05, verdict: approve, open: "carried by coordinator: same tree as defa5dc860 (git diff empty); only the Amp-Thread-ID trailer was removed from the commit message"}
  - {reviewer: sol, head: "793a635e4b", date: 2026-11-05, verdict: approve, open: "carried by coordinator: same tree as defa5dc860 (git diff empty); only the Amp-Thread-ID trailer was removed from the commit message"}
---

# Read the logger once in EventReporter::LogSubscriber#emit and #consumes?

[`emit` and `consumes?`](https://github.com/rails/rails/blob/8b77cc819b9cae8474619b499094fe1fe0df9460/activesupport/lib/active_support/event_reporter/log_subscriber.rb#L63-L97) look up `logger` for the nil check and again in `log_level_satisfied?`. Each lookup goes through `self.class.logger` and `default_logger` to the framework's logger, such as `ActionController::Base.logger`. The event reporter asks `consumes?` before it builds an event, and `emit` checks again when it logs, so a controller request with logging at `:info` makes these checks six times.

This passes the logger they already have to `log_level_satisfied?`, so the level check uses the logger from the nil check, even if a `logger` override would return another one on a second call.

BENCH_TABLE

## For Thomas

Replaces the closed #59674 (closed 2026-11-05 as too small at `:fatal`); reopened on the logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7). Same change as 793a635e4b, rebased on 8b77cc819b (5e9d73deca); the tests now sit next to the log-condition test from 632d2f4100. Receipts in bench/upstream/pm3: probe (692 results, 14 differ, all switching-logger overrides, the disclosed boundary), tests fail on main's code, suites (checks/). The rest of the gate path and why it is not in here: note above and the report.
