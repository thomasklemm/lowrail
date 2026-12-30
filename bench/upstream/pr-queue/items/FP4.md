---
id: FP4
repo: rails/rails
fork: thomasklemm/rails
kind: fix
area: Action View time_tag
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
branch: preserve-time-tag-options
head: "2efd19fd3727949eaafc768a8f9efe157a41a35b"
base: main
built_on: "d0b049e3135e607a48c359957869917320914601"
introduced_by: "33cc36678b7ff5ac84407df17475e1b3ffc9a2d8"
impact: "The second date in a list loses its format on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, bench/upstream/forgotten-places-1230/dates.rb, docs/upstream/forgotten-places-1230.md]
rank: 11
risky: false
contributing: "Read CONTRIBUTING and template. One change, explain why, failing regression test, no CHANGELOG for minor fixes. No CLA, sign-off or AI disclosure requested there. No AI_POLICY found."
ci: {head: "2efd19fd3727949eaafc768a8f9efe157a41a35b", ran: ["cd actionview && PARALLEL_WORKERS=2 BUNDLE_GEMFILE=$PWD/../../Gemfile bin/test (component bundle, 3475 tests, one skip)", "rubocop _1.90.0_ actionview/lib/action_view/helpers/date_helper.rb actionview/test/template/date_helper_test.rb"], skipped: ["Full Rails bundle and hosted Buildkite not run. One Action View skip on Ruby 4.1."]}
state: reviewed
pr:
note: "Thomas approved opening. The coordinator opens it when a Rails slot frees up."
ownership: {date: 2026-12-30, checked: ["open PRs naming 33cc36678b7ff5ac84407df17475e1b3ffc9a2d8","open PRs naming time_tag that change actionview/lib/action_view/helpers/date_helper.rb"], hits: ["names time_tag, changes its file (1 open PRs name it): rails/rails#59199 (PR, open, namespaceMarcello): Skip TimeWithZone#to_time in time_ago_in_words"]}
passes:
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "2efd19fd3727949eaafc768a8f9efe157a41a35b", date: 2026-12-30, verdict: approve, open: "Checked original format commit, HTML and evaluation order, example, 60 fresh cases and hash variants. Exact draft approved. No blockers."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "2efd19fd3727949eaafc768a8f9efe157a41a35b", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified example, 630 input combinations, red and green, date tests, lint, history and exact draft. No blockers."}
  - {reviewer: thomas, head: "2efd19fd3727949eaafc768a8f9efe157a41a35b", date: 2026-12-30, verdict: approve, open: "saw what breaks and the commit link; approved opening it when a slot frees up"}
---

# Keep the format when reusing time_tag options

When a list of dates shares an options hash, only the first date uses the requested format:

```ruby
options = { format: "%Y" }
dates.map { |date| time_tag(date, options) }
```

`time_tag` deletes `:format` before passing the HTML attributes to `content_tag`. Delete it from a copy so the next date uses the same format.

## For Thomas

`opts = { format: "%Y" }; 2.times { time_tag(Date.new(2024, 5, 2), opts) }` changes the label from 2024 to May 02, 2024. Like the earlier asset helper fixes, this consumes the caller's options. See FP5–9 for other writes and the linked searches.
