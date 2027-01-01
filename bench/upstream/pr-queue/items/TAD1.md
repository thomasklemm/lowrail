---
id: TAD1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: "Active Support, Time#advance"
reviewer: "rafaelfranca / byroot"
branch: time-advance-utc
head: "9de96cb2d273946155a3339f729ade2f173f2f10"
base: main
built_on: "ec92f1ca33"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d325-b060-7020-89e3-eee95715ef3b
impact: "30.days.ago, tomorrow and beginning_of_week without a Date: whole requests on Lobsters run 2.05% fewer instructions under YJIT (A/A 0.01%) and 1.2 to 1.4% fewer in the interpreter, with 900 to 3,600 objects less. Per call 30.days.ago -31% under YJIT, 18 to 13 objects. Time#advance costs 0.2% or more in 32 of 149 census workloads, 0.17% on average. Calls with months +2 to 3%, times with an offset +0.4 to 1.2% instructions"
evidence: [bench/upstream/time_advance/runs-2027-01-01.tar.xz]
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests; benchmarks for a performance change; no CHANGELOG for a refactoring without visible change"
ci: {head: "9de96cb2d273946155a3339f729ade2f173f2f10", ran: ["Active Support's test files in one process on Ruby 4.1.0: 5,353 runs, the same 2 BacktraceCleaner failures as on ec92f1ca33", "rubocop 1.90.0 with Rails' configuration on the two changed files: no offenses"], skipped: ["Redis and Memcached cache store tests: their gems were not installed", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: held
pr:
note: "2027-01-01: held by the coordinator, and Thomas can overrule it: two guards and a small loss on months for 2% on date-heavy pages, and rafaelfranca closed 61002 for that reason. ZJIT --wall, 30 rounds, claims a loss on the calls that can't use the shortcut: advance(months: -1) +3.1% [+0.6, +5.8], A/A -0.9% [-2.2, +0.1]; offset time +2.5% [+0.5, +4.0], A/A -1.7% [-2.8, +0.4]. Explained: utc? and two option reads before the calendar path, 0.03 to 0.05 us of 1.4 us. Needs Thomas to accept it, and his OK as a performance PR. The branch exists only locally; build it from bench/upstream/time_advance/advance.patch and push it to the fork first. Tests were not rerun on a Rails main newer than ec92f1ca33; the patch merges cleanly with 789de24219. Guards: days.is_a?(Integer) for bigdecimal 3.x, whose divmod returns a BigDecimal that BigDecimal.limit rounds; the seconds check for leap-second zone data. Probe: 8 environments, about 143,000 cases each, 0 differences."
passes:
  - {reviewer: astra, orb: TU-035P2CHoaswzNrZNXZNGTm, head: "9de96cb2d273946155a3339f729ade2f173f2f10", date: 2027-01-01, verdict: approve, open: "no test covers the Integer guard or the leap-second guard. It would hold the PR unless a real request shows a convincing gain; it approved before the request numbers of this head existed"}
  - {reviewer: astra, orb: TU-035P2CHoaswzNrZNXZNGTm, head: "7af59810a2f088894688483de56f10e0585938e9", date: 2027-01-01, verdict: approve, open: "say 'use this path too' instead of 'get faster too'; done on 9de96cb2d2"}
  - {reviewer: neon, orb: TU-035P2CJOMixY3Ts0K7Lsn3, head: "7af59810a2f088894688483de56f10e0585938e9", date: 2027-01-01, verdict: approve, open: "proposed the nil check that is the only code change on 9de96cb2d2. It could not run on that head: no device had Amp open for Gemini"}
  - {reviewer: neon, orb: TU-035P2CJOMixY3Ts0K7Lsn3, head: "1c46d59ce9701ee2e4a8f52cb42e993ab58faaef", date: 2027-01-01, verdict: changes, open: "Time.at goes through Active Support's wrapper and allocates 2 objects more; wrong versions pass the tests. Both reproduced and fixed"}
  - {reviewer: astra, orb: TU-035P2CHoaswzNrZNXZNGTm, head: "e6c440fda3", date: 2027-01-01, verdict: changes, open: "wrong time for BigDecimal days with bigdecimal 3.x under BigDecimal.limit, and with leap-second zone data. Both reproduced and fixed"}
---

# Advance UTC times by whole days without a `Date`

`Time#advance` converts the time to a `Date`, advances it, and builds a new time with `Time#change`. For UTC times, this adds whole days and weeks as seconds instead. `TimeWithZone` keeps its local time as a UTC `Time`, so `30.days.ago`, `tomorrow` and `beginning_of_week` use this path too.

Years, months and times that are not UTC are calculated as before. So are fractional results from `BigDecimal` 3.x and days across a leap second, if the system's time zone data has them.

On Ruby 4.1.0 with YJIT:

| | Objects, before | Objects, after | Calls/s, before | Calls/s, after |
| --- | ---: | ---: | ---: | ---: |
| `utc_time.advance(days: -30)` | 9 | 4 | 549k | 1,330k |
| `30.days.ago`, New York time zone | 18 | 13 | 265k | 382k |
| `beginning_of_week`, New York time zone | 16 | 11 | 255k | 353k |
| `utc_time.advance(months: -1)` | 8 | 8 | 560k | 520k |

Without a JIT, `30.days.ago` goes from 140k to 171k calls per second. A page of Lobsters with 100 stories allocates 3,600 of 83,000 objects less and runs 2% fewer instructions.

Calls with years or months get a little slower, because they now check first whether the calendar is needed.

## For Thomas

What is slow: every `30.days.ago` turns the time into a date, moves the date and builds a time again. In UTC a day always has the same number of seconds, so adding them gives the same answer. Rails keeps the local time of a time with a zone as UTC internally, so this covers the usual calls.

What changes: that one method gets a shortcut for days and weeks. Months and years still need the calendar.

What it brings: story lists on Lobsters, which compare dates for every story, run 2% fewer instructions. Most pages don't notice. In return, calls with months or years get 2 to 3% slower, about 0.04 µs each. That is the point to accept or reject.

Why a maintainer may say no: rafaelfranca closed #61002, also about date calculations, because it added code for a small gain. #60484 made `Time#change` faster for UTC times and was merged on 2026-12-13. This one adds 9 lines and two guards.

Overlap: #56758, open since March, adds option validation at the top of the same method. It is another concern.
