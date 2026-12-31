---
id: DJO2
repo: rails/rails
kind: fix
area: "Active Record, disable_joins"
reviewer:
branch: find-with-ordered-disable-joins
head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526"
base: main
built_on: "903bb50d2aea9482a1b3c732b74cba87f933a1e9"
introduced_by: de6b4efa3e
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "Released behaviour, 8.1 too: find, find_by, take and last raise on a disable_joins association through an ordered association."
rank: 3
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; a CHANGELOG entry for a bug that a release has"
ci: {head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", ran: ["bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0, together with DJO1 at e94be4d50e: 11726 runs, 0 failures, 4 errors, all SqliteStructure (no sqlite3 program in the orb)", "before the CHANGELOG rebase, the has_many disable_joins test file on PostgreSQL 15: 45 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix", "the full PostgreSQL suite and MySQL"]}
state: reviewed
note: "2026-12-31 (CHANGELOG rebase): rebuilt on main 903bb50d2a from ee08fdf0a1 with script/pr-queue rebase; code diff identical, CHANGELOG entry on top of the base's; messages, authors and author dates kept, committer Thomas, no trailers. Force-pushed with a lease on ee08fdf0a1. 2026-12-31: found by comparing 98 calls with the joined association; 40 differed, on 8.1 and main alike. A wide fix that turns limit into a relation was built four times and dropped (djo2-limit-as-relation.patch, not to be opened): ordering in SQL made first 26 times slower at 5,000 through records, and picking primary keys in Ruby made where(id: 1).merge(author.comments.limit(2)).delete_all delete excluded rows and gave wrong results for limits on groups and distinct values. This fix keeps limit an Array. Left as they are: find_each and in_batches raise; offset, second and reverse_order use the wrong order. ids and pluck are DJO3. Accepted: last after an in-place limit!, offset! or merge! on the association itself now follows that limit, where 8.1 and the joined association read the whole association (nodoc methods, no Rails caller found); a scope whose last raised and was rescued stays loaded, as first does; a repeated take(n) on one association runs its query again. Only CHANGELOG.md conflicts with MNY1. Thomas agreed on 2026-12-31 to open it in the next free slot."
passes:
  - {reviewer: thomas, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: astra, orb: TU-035NttJPwhEoNS9IpyjJL5, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: opus, orb: TU-035NuNobzSpabz0BwDD6dT, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: thomas, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "approved opening it when a slot is free"}
  - {reviewer: astra, orb: TU-035NttJPwhEoNS9IpyjJL5, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "no blockers"}
  - {reviewer: opus, orb: TU-035NuNobzSpabz0BwDD6dT, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "three narrow cases accepted, see the note"}
---

# Fix finders on ordered `disable_joins` associations

On a `disable_joins` association through an ordered association, `find`, `find_by`, `take` and `last` raise:

```ruby
class Author < ApplicationRecord
  has_many :posts, -> { order(:position) }
  has_many :comments, through: :posts, disable_joins: true
end

author.comments.last # => TypeError
```

Such an association sorts its records in memory, so `limit` returns an array, but these finders expect a relation. Pick the records from the sorted ones instead, as `first` does.

## For Thomas

What breaks: an app keeps two tables in different databases and links them with `disable_joins`. If the link in between has a fixed order, looking up one record by id or asking for the last one stops with an error, on Rails 8.1 too.

What changes: these four calls answer like the same association with joins.

How likely people hit it: rarely. It takes `disable_joins` and an ordered association in between, but then `find` is an everyday call.
