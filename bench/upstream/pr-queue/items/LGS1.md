---
id: LGS1
repo: discourse/logster
kind: perf
area: Logster::Logger#add_with_opts (backtrace for messages the store drops)
reviewer:
thread: T-01a230f0-c84f-7283-a21b-c52350ec9b21
branch:
head:
base: main
built_on:
depends_on: []
stacked_on:
alternative_of:
evidence: [docs/upstream/request-time-division.md, bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz]
impact: "Discourse (census, Rails main 24b33779f4, Ruby 4.1.0 ZJIT, single-threaded Puma, TD1 route mix): Logster::Logger#add_with_opts is 1.8% of request time. Under INFO lines only, Thread::Backtrace::Location#to_s and Array#join take 1,798 of 143,173 request samples (1.26%, about 0.29 ms of 23.4 ms), about 1.36% with caller_locations; in production the Railtie sets the store to WARN, so the store drops those lines. Upper estimate (ceiling), unmeasured as a change; per-call saving unknown until a micro runs."
rank:
risky: false
state: held
pr:
note: "2026-12-25 TD1: found, not built. Exactness: subscribers (Logger#subscribe) and chained Logster loggers receive opts[:backtrace]; add_with_opts mutates the caller-supplied opts (logger.rb:85), and the message block and formatter run before the store checks its level. So skip the capture only when severity < store.level, there are no subscribers and no chained Logster::Logger, leave caller-supplied opts as they are today, and verify that store.level cannot change between the check and the store's own check; everything else keeps today's behaviour. Before building: a per-call micro (info line with a 100-frame stack) and an A/A request cohort on Discourse. Ownership: no logster PR or issue about backtrace cost found in a search (2026-12-25; #238 changed chain options, #228 copying); no formal ownership check (DECISIONS) has run, needed before any build. Repo has no AI policy, CONTRIBUTING or PR template (checked 2026-12-25). Not built because the ceiling is about 1.3% of one app's request and logster is used mainly by Discourse; the coordinator decides."
passes: []
---

# Skip the backtrace for messages the store will drop

`Logster::Logger#add_with_opts` captures `caller_locations` and joins it into a string for every message at or above
the logger's level. In production the store only keeps `WARN` and above, so for `INFO` messages the backtrace is
built and then discarded by `BaseStore#report`.

This skips building it when the store will drop the message and nothing else receives it: no subscribers and no
chained Logster loggers. Messages the store keeps, anything passed to subscribers or chained loggers, and the options
a caller passes in are unchanged.
