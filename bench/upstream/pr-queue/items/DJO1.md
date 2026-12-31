---
id: DJO1
repo: rails/rails
kind: fix
area: "Active Record, disable_joins"
reviewer:
branch: one-and-many-with-disable-joins
head: "924b739f230fc84986557725c7fee31257d84e00"
base: main
built_on: "a08502b3e0"
introduced_by: b16ddf919f
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "Unreleased 8.2 regression: one? and many? always return false on a disable_joins association through an ordered association."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a bug that no release has"
ci: {head: "e94be4d50ea8a171bbfa7d31fbc63adf0c4349ac", ran: ["bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11699 runs, 0 failures, 4 errors, all SqliteStructure (no sqlite3 program in the orb)", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix", "PostgreSQL and MySQL"]}
state: merged
pr: 61290
note: "2026-12-30: found by Opus while reviewing MNY1. b16ddf919f (59575) counts with :all so that multiple select values work; its message does not mention arrays. limit(2).size alone was shorter, but called a size that an association extension overrides. Looked left and right: about 45 methods on such an association compared with main and 8.1, only these two regressed. take, find, last and find_each raise there on 8.1 too. A comparison with the joined association then found 40 of 98 calls that differ, on 8.1 and main alike; the wider fix is being built as DJO2 and this one stays the small regression fix. 59349 (open) changes the scope of disable_joins and not this method. 2026-12-31: kamipo suggested limit(2).size in his review; adopted word for word in a second commit and answered. At 11:59 UTC he squashed both commits himself and rewrote the message; added and removed lines are the same as at e94be4d50e. An overridden size now takes part, which we had avoided; accepted, because such an app already gets the wrong size."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59575","open PRs naming limited_count that change activerecord/lib/active_record/relation.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035O4C21kmONQDQsCHolVn, head: "e94be4d50ea8a171bbfa7d31fbc63adf0c4349ac", date: 2026-12-31, verdict: approve, open: "24 cases equal in results and SQL; only an overridden size differs"}
  - {reviewer: thomas, head: "e94be4d50ea8a171bbfa7d31fbc63adf0c4349ac", date: 2026-12-31, verdict: approve, open: "approved pushing the suggestion and the reply"}
  - {reviewer: thomas, head: "9ead55abd55904ca8c92f4f85585dad517d914a0", date: 2026-12-30, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new tests with and without the fix"}
  - {reviewer: astra, orb: TU-035NrF2RPdxES5xpTsacU6, head: "906c40f4a7fca444e2faf15c5e7644477b5f7104", date: 2026-12-30, verdict: approve, open: "noted that an overridden size now takes part"}
  - {reviewer: opus, orb: TU-035NrF47uZjQcIIL6apHS1, head: "906c40f4a7fca444e2faf15c5e7644477b5f7104", date: 2026-12-30, verdict: changes, open: "an extension that overrides size changes the answer; fixed"}
  - {reviewer: astra, orb: TU-035NrF2RPdxES5xpTsacU6, head: "9ead55abd55904ca8c92f4f85585dad517d914a0", date: 2026-12-30, verdict: approve, open: "no findings"}
  - {reviewer: opus, orb: TU-035NrF47uZjQcIIL6apHS1, head: "9ead55abd55904ca8c92f4f85585dad517d914a0", date: 2026-12-30, verdict: approve, open: "no findings"}
---

# Fix `one?` and `many?` on ordered `disable_joins` associations

With a `disable_joins` association through an ordered association, `one?` and `many?` always return `false`:

```ruby
class Author < ApplicationRecord
  has_many :posts, -> { order(:position) }
  has_many :comments, through: :posts, disable_joins: true
end

author.comments.size  # => 2
author.comments.many? # => false
```

Such an association sorts and limits its records in memory, so `limit(2)` returns an array. Since #59575 (unreleased), `one?` and `many?` call `count(:all)` on it, which counts the elements equal to `:all`. Use the size of the array instead.

## For Thomas

What breaks: an app keeps two tables in different databases and links them with `disable_joins`. If the link in between has a fixed order, "is there more than one?" and "is there exactly one?" are always answered with no on Rails main. Rails 8.1 answers correctly.

What changes: both answers are right again.

How likely people hit it: rarely. It takes `disable_joins`, an ordered association in between, and one of these two methods.
