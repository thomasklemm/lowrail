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
impact: "Discourse (census, Rails main 24b33779f4, Ruby 4.1.0 ZJIT, single-threaded Puma, TD1 route mix): Logster::Logger#add_with_opts is 1.8% of request time, of which Thread::Backtrace::Location#to_s 1.1% and Array#join 0.3% build a full backtrace for every info line; in production the Railtie sets the store to WARN, so the store drops those lines and their backtrace. Estimated saving 1.4% of a single-threaded Discourse request (about 0.33 ms of 23.4 ms); unmeasured per call."
rank:
risky: false
state: held
pr:
note: "2026-12-25 TD1: found, not built. Exactness: subscribers (Logger#subscribe) and chained Logster loggers receive opts[:backtrace], so skip the capture only when severity < store.level, there are no subscribers and no chained Logster::Logger; everything else keeps today's behaviour. Before building: a per-call micro (info line with a 100-frame stack) and an A/A request cohort on Discourse. Ownership: no logster PR or issue about backtrace cost (searched 2026-12-25; #238 changed chain options, #228 copying). Repo has no AI policy, CONTRIBUTING or PR template (checked 2026-12-25). Not built because the saving is 1.4% of one app's request and logster is used mainly by Discourse; the coordinator decides."
passes: []
---

# Skip the backtrace for messages the store will drop

`Logster::Logger#add_with_opts` captures `caller_locations` and joins it into a string for every message at or above
the logger's level. In production the store only keeps `WARN` and above, so for `INFO` messages the backtrace is
built and then discarded by `BaseStore#report`.

This skips building it when the store will drop the message and nobody else can see it: no subscribers and no chained
Logster loggers. Messages the store keeps, and anything passed to subscribers or chained loggers, are unchanged.
