---
id: TWG1
repo: rails/rails
kind: fix
area: "Active Support, TimeWithZone from a DateTime in a daylight saving gap"
reviewer: kamipo
branch: time-with-zone-gap-from-datetime-2
head: "18cfe032c352ba56c9389f75418f4a45011bcfe3"
base: main
built_on: "5a38d9417ec251b1d9af6f01de88e0cb7193674d"
introduced_by: 59475
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/twg1]
impact: "Unreleased 8.2 regression since 2026-10-31: TimeWithZone.new(nil, zone, datetime) at a local time that daylight saving time skips returns a time 3,600 days later. icalendar builds its dates this way; one Zammad spec fails on it. Main only, no released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "18cfe032c352ba56c9389f75418f4a45011bcfe3", ran: ["Active Support time_zone, time_with_zone and date_time tests, Ruby 4.1.0: no failures","all Active Support tests except Redis and Memcached in one process: 2 backtrace cleaner failures, which main also has in that setup", "bundle exec rubocop on the changed files"], skipped: ["the full Active Support rake run passed on 47742bd6a7, the same code before the rebase and a comment fix, not rerun","the other Ruby versions of the CI matrix"]}
state: merged
pr: 61200
note: "2026-12-30: Thomas approved opening it once Neon approved. Rebased; the method comment no longer says seconds (Neon), the commit message names the cause by SHA. Neon also found that adding an Integer to a TimeWithZone built from a DateTime adds days; 8.1 does that too, so it is not part of this fix. 2026-12-30: found by the app-suite run of Zammad."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59475","open PRs naming spring_forward_gap_for_local that change activesupport/lib/active_support/values/time_zone.rb"], hits: []}
passes:
  - {reviewer: thomas, head: "18cfe032c352ba56c9389f75418f4a45011bcfe3", date: 2026-12-30, verdict: approve, open: "told us to follow the recommendation, which was to open after Neon's approval; no separate review of this head recorded"}
  - {reviewer: astra, orb: TU-035NcSGTrGiINFx9ehVdmY, head: "18cfe032c352ba56c9389f75418f4a45011bcfe3", date: 2026-12-30, verdict: approve, open: "no findings on code or test; body wording on icalendar made exact"}
  - {reviewer: neon, orb: TU-035Nc9x8IhYaHMTNndMDST, head: "47742bd6a7928a26b92c1811b72a6dba7fd74614", date: 2026-12-30, verdict: nits, open: "no blockers; stale method comment, fixed in 18cfe032c3; 20,177 transitions in 597 zones without a difference between Time and DateTime"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "47742bd6a7928a26b92c1811b72a6dba7fd74614", date: 2026-12-30, verdict: approve, open: "no findings on code, test or message; the body's icalendar sentence is now the reviewer's wording; two Active Support time-zone files, no full suite by the reviewer"}
---

# Shift a `DateTime` in a DST gap by seconds, not days

A local time that falls in a spring-forward gap moves forward by the length of the gap. #59475 replaced the `1.hour` there with an Integer number of seconds. Adding an Integer to a `DateTime` adds days, so a `TimeWithZone` built from a local `DateTime` in a one-hour gap moves 3,600 days ahead:

```ruby
zone = ActiveSupport::TimeZone["America/New_York"]
ActiveSupport::TimeWithZone.new(nil, zone, DateTime.new(2026, 3, 8, 2, 30))
# Before: 2036-01-15 02:30:00 -0500
# After:  2026-03-08 03:30:00 -0400
```

With Active Support, icalendar uses this constructor for local date-times with a TZID. This returns the gap as a Duration, which adds the same amount to a `Time` and a `DateTime`.

## For Thomas

What breaks: When clocks go forward, an hour is skipped. Rails moves a time in that hour past the gap. On main, it moves one kind of time value by 3,600 days instead of 3,600 seconds, so a calendar entry in 2026 lands in 2036.

What changes: The gap is again a length of time instead of a bare number, so both kinds of value move by the same amount.
