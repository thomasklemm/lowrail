---
id: TGZ1
repo: rails/rails
kind: fix
area: "Active Support, Time with a zone object"
reviewer:
branch: time-change-in-a-dst-gap
head: "1710a7f559d191d80c0238454483f530e8f49f0f"
base: main
built_on: "e0ab9a5c5961f05cf576670078cf138cebaa9cbb"
introduced_by: 
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "Time#change, + 1.day and similar raise TZInfo::PeriodNotFound for a Time with a zone object when the result falls in the hour a DST change skips. 8.1 does the same."
rank: 11
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a bug that no release has"
ci: {head: "1710a7f559d191d80c0238454483f530e8f49f0f", ran: ["on this head, Ruby 4.1.0: four Active Support time test files, 0 failures","before the CHANGELOG-only rebase, on 59acd3ad5f: all activesupport tests except Redis and Memcached, Ruby 4.1.0: 5373 runs, 2 failures, both BacktraceCleanerCleanLocationsTest and the same on main", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix", "PostgreSQL and MySQL"]}
state: reviewed
pr:
note: "2027-01-01 (checked on main e0ab9a5c59): four Active Support time test files pass on Ruby 4.1.0; exactly the two new tests fail without the change. 2027-01-01 (CHANGELOG rebase): rebuilt on main e0ab9a5c59 from 59acd3ad5f with script/pr-queue rebase; code diff identical, CHANGELOG entry on top of the base's; messages, authors and author dates kept, committer Thomas, no trailers. Force-pushed with a lease on 59acd3ad5f. 2026-12-30: limit of our merged 59617. Released behaviour, so it has a CHANGELOG entry. Opus checked every gap of every TZInfo zone from 1840 to 2038 (795,390 cases) against a separate calculation: no wrong result. The gap helper also needed the Numeric extensions, which core_ext/time does not load. Known and left alone: adding a day and an hour at once can differ from TimeWithZone, because Time#advance adds hours separately; an explicit offset: with a zone object still raises."
ownership: {date: 2026-12-30, checked: ["open PRs naming change, get_period_and_ensure_valid_local_time, spring_forward_gap_for_local that change activesupport/CHANGELOG.md, activesupport/lib/active_support/core_ext/time/calculations.rb, activesupport/lib/active_support/time_with_zone.rb, activesupport/lib/active_support/values/time_zone.rb"], hits: ["names change, changes its file (1078 open PRs name it): rails/rails#58858 (PR, open, alexdodduk): Change SecureRandom.base32 to SecureRandom.base30","names change, changes its file (1078 open PRs name it): rails/rails#59420 (PR, open, dhruv-techdev): Fix TimeWithZone#change(offset:) returning a different offset during DST","names change, changes its file (1078 open PRs name it): rails/rails#45902 (PR, open, vlad-pisanov): Validate option keys passed to #change()","names change, changes its file (1078 open PRs name it): rails/rails#60875 (PR, open, yahonda): Use the native `Module#descendants` on Ruby 4.1+","names change, changes its file (1078 open PRs name it): rails/rails#61057 (PR, open, hammadxcm): Fix `Time.at` raising `TypeError` for `TimeWithZone` and `DateTime` with `in:`","names change, changes its file (1078 open PRs name it): rails/rails#60528 (PR, open, akhilgkrishnan): Raise ArgumentError for invalid calendar dates in TimeZone#iso8601 and #rfc3339","names change, changes its file (1078 open PRs name it): rails/rails#60736 (PR, open, danyiimp): Fix number_to_currency rounding negative amounts with asymmetric round modes"]}
passes:
  - {reviewer: thomas, head: "1710a7f559d191d80c0238454483f530e8f49f0f", date: 2027-01-01, verdict: approve, open: "carried by coordinator from 59acd3ad5f: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main e0ab9a5c59"}
  - {reviewer: astra, orb: TU-035NrF2RPdxES5xpTsacU6, head: "1710a7f559d191d80c0238454483f530e8f49f0f", date: 2027-01-01, verdict: approve, open: "carried by coordinator from 59acd3ad5f: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main e0ab9a5c59"}
  - {reviewer: opus, orb: TU-035NrF47uZjQcIIL6apHS1, head: "1710a7f559d191d80c0238454483f530e8f49f0f", date: 2027-01-01, verdict: approve, open: "carried by coordinator from 59acd3ad5f: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main e0ab9a5c59"}
  - {reviewer: thomas, head: "59acd3ad5f40741fec4d9402e3181259418e3e19", date: 2026-12-30, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new tests with and without the fix"}
  - {reviewer: astra, orb: TU-035NrF2RPdxES5xpTsacU6, head: "d6eacf6bb5fc6fad07b15fe761d7faa1b43cd9f9", date: 2026-12-30, verdict: changes, open: "NoMethodError when only core_ext/time is loaded; fixed"}
  - {reviewer: opus, orb: TU-035NrF47uZjQcIIL6apHS1, head: "d6eacf6bb5fc6fad07b15fe761d7faa1b43cd9f9", date: 2026-12-30, verdict: approve, open: "no findings"}
  - {reviewer: astra, orb: TU-035NrF2RPdxES5xpTsacU6, head: "59acd3ad5f40741fec4d9402e3181259418e3e19", date: 2026-12-30, verdict: approve, open: "no findings"}
  - {reviewer: opus, orb: TU-035NrF47uZjQcIIL6apHS1, head: "59acd3ad5f40741fec4d9402e3181259418e3e19", date: 2026-12-30, verdict: approve, open: "no test covers loading only core_ext/time; checked by hand in fresh processes"}
---

# Don't raise in `Time#change` for a local time in a DST gap

In Berlin, clocks skip from 02:00 to 03:00 on March 29, 2026. Adding a day to March 28 at 02:30 works for a `TimeWithZone`, but raises for the `Time` that its `to_time` returns:

```ruby
Time.zone = "Europe/Berlin"
time = Time.zone.local(2026, 3, 28, 2, 30)

time + 1.day         # => Sun, 29 Mar 2026 03:30:00 CEST +02:00
time.to_time + 1.day # => TZInfo::PeriodNotFound
```

`Time.new` can't build the skipped local time. Resolve it with `TimeWithZone`, then convert it to a `Time` with the original zone object. Zone objects that Active Support can't look up still raise.

The gap calculation now builds its durations with `Duration`, because `core_ext/time` doesn't load the `Numeric` extensions.

## For Thomas

What breaks: in spring, one hour of the night doesn't exist. If a calculation such as "tomorrow, same time" lands in it, Rails raises an error for one kind of time object. The other kind moves the time forward by an hour.

What changes: both kinds move the time forward.

How likely people hit it: one night a year, for apps that calculate with `to_time` results.
