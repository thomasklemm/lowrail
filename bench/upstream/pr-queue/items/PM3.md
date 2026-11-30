---
id: PM3
repo: rails/rails
kind: perf
area: Active Support, event reporter
reviewer: gmcgibbon (EventReporter::LogSubscriber, aebcb61520), amatsuda (consumes?, 81d95a3f74)
branch: thomasklemm/log-subscriber-logger-once
head: "117167e8498c3fedc3f579685ed316f983dc87a4"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/pm3]
impact: "Minimal API app with generated :info logging: GET /items/42 uses 1.0% fewer Callgrind instructions (interpreter), 0.5% fewer (YJIT), 0.4% fewer (ZJIT), all beyond their A/A spreads with flat JIT windows. Interpreter census with logging as generated: unweighted mean −0.14%; 13 decreases and one increase among 26 workloads exceed both A/A spreads; range −0.70% to +1.35% (redprints-cfp GET home). consumes? −14% / −7%, emitting? −10% / −4% (interpreter / YJIT). No wall-time claim."
rank: 13
risky: false
state: built
pr: 59674
note: "Boundary (thermos-sol): one logger lookup instead of two, so a getter returning a different object (override or framework logger reassigned in between) and getter side effects on the skipped call differ. 2026-11-30 (Thomas via coordinator): reopen with better metrics; this replaces the earlier 'stays closed'. Rebased on main 8b77cc819b as 5e9d73deca: one test conflict with 632d2f4100 (log conditions), both tests kept; the lib change applies unchanged. Scope kept: the rest of the logged-request gate path is owned by open PRs (Rails::Rack::Logger and BroadcastLogger dispatch, the Started line), deliberate (event_methods' Ractor-local store) or unreachable from framework requests (ActiveSupport::LogSubscriber#silenced?); the EventReporter#emitting? double gate (RF2) is now unowned but needs a gate/notify redesign, its own item. Nothing from #58957 is used. Earlier: 2026-11-30 (Thomas): stays closed, decided on the logging-on evidence. 2026-11-30 (coordinator): not reopened. Logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7): log_level_satisfied? is 5% of a minimal request with logging at info but a census mean of 0.87% (0.34% at :fatal), it was closed once already, and the area sits next to linyiru's open #58957; put to Thomas with the recommendation not to reopen now. Earlier: parked idea: #59674 closed 2026-11-05 (Thomas), exact and reviewed but too small to move a whole request; not to be reopened as is. Branch kept"
ownership: {date: 2026-11-30, checked: ["open PRs naming emit, consumes?, log_level_satisfied? that change activesupport/lib/active_support/event_reporter/log_subscriber.rb"], hits: ["names emit, changes its file (49 open PRs name it): rails/rails#59717 (PR, open, sampokuokkanen): Skip capturing source_location for subscribers that don't read it"]}
passes:
  - {reviewer: thermos-sol, orb: T-01a22e5c-d484-73d7-9038-c21c4a0f5706, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-11-30, verdict: changes, open: "benchmark delta: emitting? YJIT main 12,700 (adopted, same as opus); census beyond-A/A count corrected to 13 decreases + 1 increase (redprints-cfp GET home +1.35%; it was −1.88% in the discarded first pair), impact replaced verbatim; both approved without another round; raw-data verifier matched all cells, 48 JIT windows flat, 104 census logs"}
  - {reviewer: opus, orb: T-01a22e5c-de1a-7541-86bf-74b452c24114, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-11-30, verdict: changes, open: "tests, commit message and body prose approved; must-fix adopted verbatim: emitting? YJIT main cell 12,709 -> 12,700 (mean of both base runs); other cells, heading and ZJIT sentence confirmed; nit: per call vs per request"}
  - {reviewer: thermos-sol, orb: T-01a22e5c-d484-73d7-9038-c21c4a0f5706, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-11-30, verdict: approve, open: "code, tests, commit message and body paragraphs 1-2 approved; rafaelfranca criterion PASS by construction; own 45-case probe: 10 differences (8 condition-driven reassignment, 2 same-object getter side effects) inside the omitted-lookup boundary; boundary includes skipped getter side effects, not only different returned objects; BENCH_TABLE pending; optional wording nits not applied"}
  - {reviewer: opus, orb: T-01a22e5c-de1a-7541-86bf-74b452c24114, head: "5e9d73decadf6bb2fe1dcc74eabae847dc8720a0", date: 2026-11-30, verdict: changes, open: "lib approved; rafaelfranca criterion met by construction (base-class emit/consumes?, no declaration); scope: no missed exact change. Must-fixes adopted verbatim in 117167e849: drop lookup-count asserts; disclosure widened to a framework logger reassigned between reads (its probe: info->nil main raises, info->error main false/PM3 true, error->info main true/PM3 false); six checks sentence. Nits not applied: per/in in subject (applied), up to twice"}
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

[`emit` and `consumes?`](https://github.com/rails/rails/blob/8b77cc819b9cae8474619b499094fe1fe0df9460/activesupport/lib/active_support/event_reporter/log_subscriber.rb#L63-L97) look up `logger` for the nil check and again in `log_level_satisfied?`. Each lookup goes through `self.class.logger` and `default_logger` to the framework's logger, such as `ActionController::Base.logger`. Action Controller calls `emitting?` before it builds each of its two request events, `notify` asks `consumes?` again, and `emit` checks once more when it logs, so a request with logging at `:info` makes these checks at least six times.

This passes the logger they already have to `log_level_satisfied?`, so the level check uses the logger from the nil check even if `logger` would return a different one on a second call, such as when the framework's logger is reassigned in between.

Callgrind instructions per call in a new `rails new --api` app in production, with logging as generated, Ruby 4.0.10, objects unchanged:

| | main | this change |
|---|---:|---:|
| `GET /items/42` (JSON), no JIT | 1,247,048 | 1,234,851 (−1.0%) |
| `GET /items/42` (JSON), YJIT | 718,423 | 714,887 (−0.5%) |
| `ActionController::LogSubscriber#consumes?`, YJIT | 7,797 | 7,239 (−7.2%) |
| `EventReporter#emitting?`, YJIT | 12,700 | 12,136 (−4.4%) |

With ZJIT on Ruby master the request takes 0.4% fewer instructions.

## For Thomas

Replaces the closed #59674 (closed 2026-11-05 as too small at `:fatal`); reopened on the logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7). Same lib change as 793a635e4b, rebased on 8b77cc819b (5e9d73deca, then 117167e849: opus's must-fixes adopted verbatim: tests assert behaviour, not lookup counts; boundary widened to a reassigned framework logger; the six checks spelled out); the tests now sit next to the log-condition test from 632d2f4100. Receipts in bench/upstream/pm3: probe (692 results, 14 differ, all switching-logger overrides, the disclosed boundary), tests fail on main's code, suites (checks/). The rest of the gate path and why it is not in here: note above and the report.
