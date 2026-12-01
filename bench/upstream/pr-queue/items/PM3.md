---
id: PM3
repo: rails/rails
kind: perf
area: Active Support, event reporter
reviewer: gmcgibbon (EventReporter::LogSubscriber, aebcb61520), amatsuda (consumes?, 81d95a3f74)
branch: thomasklemm/log-subscriber-logger-once
head: "4993ed01dac85837b9eb6e0714f683a02ad6bfa8"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/pm3]
impact: "Minimal API app with generated :info logging: GET /items/42 uses 1.0% fewer Callgrind instructions (interpreter), 0.5% fewer (YJIT), 0.4% fewer (ZJIT), all beyond their A/A spreads with flat JIT windows. Interpreter census with logging as generated: unweighted mean −0.14%; 13 decreases and one increase among 26 workloads exceed both A/A spreads; range −0.70% to +1.35% (redprints-cfp GET home). consumes? −14% / −7%, emitting? −10% / −4% (interpreter / YJIT). No wall-time claim."
rank: 13
risky: false
state: closed
pr: 60073
note: "2026-12-01 closed by fatkodima at 08:45 UTC, without other review: 'This will not make a difference in real world apps.' (https://github.com/rails/rails/pull/60073#issuecomment-7305743419). Thomas: leave it closed, keep OO1 (60075) open. Lesson: a whole-request gain near 1% on a logging path does not convince this reviewer; future logging-path items need a larger effect or a clearer real-app cost. Earlier: 2026-12-01 (Thomas via coordinator): pushed 4993ed01da with a lease over 117167e849: SwitchingLoggerSubscriber and its two tests removed (they pinned one logger read per call through a contrived getter, a lookup count in disguise; skipkayhil asked the same of RF1). Lib diff unchanged; commit message lost only its sentence about the tests; body unchanged (never mentioned them). Nil case checked and not worth a test: on main a logger that turns nil between the two reads raises NoMethodError in consumes? and emit, the head does not; it needs a concurrent reassignment to nil (checks/suites-4993ed01da.txt, probe/nil_probe.rb). Suites on the head, Ruby 4.0.9: event_reporter 78 runs and controller log subscriber 41 runs, 0 failures. Thomas approved the push himself and waived thermos-sol and opus for this delta; no passes on 4993ed01da. Earlier 2026-12-01: opened as rails/rails#60073 (replaces #59674). Pushed 117167e849 with a lease over 793a635e4b; GitHub refused to reopen #59674 (422: branch was force-pushed), so it opens as a new PR that names #59674. Body micro from body/PM3-ips-gated: upstream-bench --ips 5 YJIT core 2, consumes? +9.1% A/A 0.48%, emitting? +4.6% A/A 2.48%, JIT-flat in 15 windows. The native benchmark-ips values reproduce the saved output, but their timed reports did not record JIT-stability counters. No YJIT timing improvement is established by this cohort (body/PM3-ips-body); a gated rerun under upstream-bench replaces it (body/PM3-ips-gated). Timing (16 vCPU Intel Xeon @ 2.60GHz, core 2, nothing else running): body script pm3_ips.rb best of 5, consumes? 1.581M (A/A 1.570M/1.581M) → 1.739M, emitting? 941.9k/933.5k → 1.005M (body/PM3-ips-body); upstream-bench YJIT ips whole request +1.7% i/s, A/A 0.45% (body/PM3-ips); ZJIT --wall 30 rounds: GET /ok +0.2% [−1.1, +1.8] JIT-flat, inside noise; /items/42 and the gate calls not JIT-flat, no claim (body/PM3-wall-zjit). The request-level claim is instructions only. Boundary (thermos-sol): one logger lookup instead of two, so a getter returning a different object (override or framework logger reassigned in between) and getter side effects on the skipped call differ. 2026-11-30 (Thomas via coordinator): reopen with better metrics; this replaces the earlier 'stays closed'. Rebased on main 8b77cc819b as 5e9d73deca: one test conflict with 632d2f4100 (log conditions), both tests kept; the lib change applies unchanged. Scope kept: the rest of the logged-request gate path is owned by open PRs (Rails::Rack::Logger and BroadcastLogger dispatch, the Started line), deliberate (event_methods' Ractor-local store) or unreachable from framework requests (ActiveSupport::LogSubscriber#silenced?); the EventReporter#emitting? double gate (RF2) is now unowned but needs a gate/notify redesign, its own item. Nothing from #58957 is used. Earlier: 2026-11-30 (Thomas): stays closed, decided on the logging-on evidence. 2026-11-30 (coordinator): not reopened. Logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7): log_level_satisfied? is 5% of a minimal request with logging at info but a census mean of 0.87% (0.34% at :fatal), it was closed once already, and the area sits next to linyiru's open #58957; put to Thomas with the recommendation not to reopen now. Earlier: parked idea: #59674 closed 2026-11-05 (Thomas), exact and reviewed but too small to move a whole request; not to be reopened as is. Branch kept"
ownership: {date: 2026-11-30, checked: ["open PRs naming emit, consumes?, log_level_satisfied? that change activesupport/lib/active_support/event_reporter/log_subscriber.rb"], hits: ["names emit, changes its file (49 open PRs name it): rails/rails#59717 (PR, open, sampokuokkanen): Skip capturing source_location for subscribers that don't read it"]}
passes:
  - {reviewer: thermos-sol, orb: T-01a22e5c-d484-73d7-9038-c21c4a0f5706, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-12-01, verdict: approve, open: "replaces-#59674 line approved as written; fork branch confirmed at 117167e849"}
  - {reviewer: thermos-sol, orb: T-01a22e5c-d484-73d7-9038-c21c4a0f5706, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-12-01, verdict: approve, open: "gated ips body delta at b246b319 approved: 15 flat processes per case, consumes? +9.07% A/A 0.48%, emitting? +4.57% A/A 2.48%; body lines match raw; instruction sentence approved; rafaelfranca PASS"}
  - {reviewer: thermos-sol, orb: T-01a22e5c-d484-73d7-9038-c21c4a0f5706, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-12-01, verdict: changes, open: "ips body delta: native pm3_ips.rb cohort lacks YJIT counters, no claim; rerun under the upstream-bench observer required; dropping the ZJIT sentence and instruction-only request claim approved; all 15 native logs and 360 ZJIT wall records verified"}
  - {reviewer: astra, orb: T-01a22ea3-3d5b-7209-9600-b96c24ac36fa, head: "117167e8498c3fedc3f579685ed316f983dc87a4", date: 2026-11-30, verdict: approve, open: "498-case differential, 12 differences all inside the omitted-lookup boundary (thread/reloader replacement, second-getter side effects); rafaelfranca criterion PASS; only Rails cited; 12 instruction cells recomputed; benchmark-ips/--wall replacement not covered (thermos-sol); receipts bench/upstream/pm3/astra"}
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

```ruby
require "bundler/inline"
gemfile do
  source "https://rubygems.org"
  gem "rails", path: ENV.fetch("RAILS")
  gem "benchmark-ips"
end
require "action_controller/railtie"

class App < Rails::Application
  config.load_defaults 8.1
  config.eager_load = true
  config.logger = ActiveSupport::Logger.new(File::NULL)
  config.secret_key_base = "x" * 64
end
App.initialize!

subscriber = ActiveSupport.event_reporter.subscribers.map { it[:subscriber] }.grep(ActionController::LogSubscriber).first
Benchmark.ips do |x|
  x.report("consumes?") { subscriber.consumes?("action_controller.request_completed") }
  x.report("emitting?") { ActiveSupport.event_reporter.emitting?("action_controller.request_completed") }
end
```

Ruby 4.0.10 with YJIT, best of 5:

```
main:         consumes?      1.453M (± 3.8%) i/s  (688.31 ns/i)
              emitting?    878.938k (± 2.0%) i/s    (1.14 μs/i)
this change:  consumes?      1.581M (± 5.0%) i/s  (632.43 ns/i)
              emitting?    907.871k (± 5.3%) i/s    (1.10 μs/i)
```

In a new `rails new --api` app in production, with logging as generated, a JSON request takes 1.0% fewer instructions without JIT and 0.5% fewer with YJIT.

This replaces #59674, which I closed when it looked too small; with logging on, it shows in whole requests.

## For Thomas

Replaces the closed #59674 (closed 2026-11-05 as too small at `:fatal`); reopened on the logging-on evidence (docs/upstream/rails-request-floor-2026-11-30.md, RF7). Same lib change as 793a635e4b, rebased on 8b77cc819b (5e9d73deca, then 117167e849: opus's must-fixes adopted verbatim: tests assert behaviour, not lookup counts; boundary widened to a reassigned framework logger; the six checks spelled out); the tests now sit next to the log-condition test from 632d2f4100. Then 4993ed01da (2026-12-01): those tests removed again, Thomas's call, lib unchanged. Receipts in bench/upstream/pm3: probe (692 results, 14 differ, all switching-logger overrides, the disclosed boundary), suites (checks/). The rest of the gate path and why it is not in here: note above and the report.
