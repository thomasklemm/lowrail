---
id: IRT1
repo: rails/rails
kind: fix
area: "Active Record, counters and readonly attributes"
reviewer:
branch: increment-readonly-touch
head: "19a6092c37aa1942c3b8bd0c362b9dc166a0936d"
base: main
built_on: "903bb50d2a"
introduced_by: 60820
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression since 2026-12-24: increment! and decrement! with touch raise ReadonlyAttributeError after updating the row when a touched timestamp is attr_readonly, and creating a child whose belongs_to has counter_cache: true and touches such a column fails and is rolled back. 8.1 works. Narrow: it needs a readonly timestamp. No public app confirmed to hit it."
rank: 3
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "19a6092c37aa1942c3b8bd0c362b9dc166a0936d", ran: ["bundle exec rake test:sqlite3_mem in activerecord, Ruby 4.1.0: 11371 runs, 0 failures, 4 errors because this machine has no sqlite3 command", "persistence_test.rb with the lib of main: the new test fails", "bundle exec rubocop on the changed files"], skipped: ["PostgreSQL and MySQL", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-31: touch and saving a model whose updated_at is readonly already raise on 8.1, so the likely case is a readonly column of the app, such as last_voted_at, on a parent whose children are only created. Editing or touching such a child raises on 8.1 too. Raising before the query would break calls that work on 8.1; update_columns, update_counters and touch_all accept readonly timestamps through touch. GRO1 replaced the same call for values the database returns. Not fixed, same on 8.1: a readonly lock_version, or one missing from the select, makes increment! raise after the update. Opus ran 36,288 cases per version with the setting on and off: nothing that worked on 8.1 fails with the fix."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #60820","open PRs naming increment! that change activerecord/lib/active_record/persistence.rb"], hits: ["names increment!, changes its file (23 open PRs name it): rails/rails#47358 (PR, open, pjambet): Use current scope for `CounterCache::ClassMethods#update_counters`","names increment!, changes its file (23 open PRs name it): rails/rails#58619 (PR, open, OuYangJinTing): Add ActiveRecord::Base.skip_callback_monitor","names increment!, changes its file (23 open PRs name it): rails/rails#48513 (PR, open, TakuyaKurimoto): Allow insert_all/upsert_all to use an array of models","names increment!, changes its file (23 open PRs name it): rails/rails#57518 (PR, open, bensheldon): Expose `previously_affected_rows` on Active Record instances after create/update/destroy events and `scoping(all_queries: true)` to allow granular alternative to `Locking::Optimistic`"]}
passes:
  - {reviewer: thomas, head: "19a6092c37aa1942c3b8bd0c362b9dc166a0936d", date: 2026-12-31, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new tests with and without the fix on current main"}
  - {reviewer: astra, orb: TU-035ODAL9pJiRkoyCQvNzi8, head: "eaffffabea2ffc847fb9652f958477926106f361", date: 2026-12-31, verdict: approve, open: "no blockers; the example lacked has_many and the test did not prove that the timestamps change. Both fixed in 19a6092c37"}
  - {reviewer: opus, orb: TU-035ODAN8qe9zKaiXgnvXZn, head: "eaffffabea2ffc847fb9652f958477926106f361", date: 2026-12-31, verdict: approve, open: "no blockers; wording and an example with append-only children, taken"}
  - {reviewer: astra, orb: TU-035ODAL9pJiRkoyCQvNzi8, head: "19a6092c37aa1942c3b8bd0c362b9dc166a0936d", date: 2026-12-31, verdict: approve}
  - {reviewer: opus, orb: TU-035ODAN8qe9zKaiXgnvXZn, head: "19a6092c37aa1942c3b8bd0c362b9dc166a0936d", date: 2026-12-31, verdict: approve}
---

# Fix `increment!` with `touch` when the timestamp is readonly

```ruby
class Post < ActiveRecord::Base
  has_many :votes
  attr_readonly :last_voted_at
end

class Vote < ActiveRecord::Base
  belongs_to :post, counter_cache: true, touch: :last_voted_at
end

post.votes.create! # => ActiveRecord::ReadonlyAttributeError
```

Since #60820, `increment!` updates the touched timestamps in memory after the query. That raises when one of them is `attr_readonly`: a bare `increment!` has already updated the row, and creating the vote is rolled back. Both work in Rails 8.1.

The readonly check is for assignments. Skip it for a value that was already written to the database.

## For Thomas

What breaks: a post counts its votes and keeps the time of the last one. The app marks that time as readonly so nobody edits it by hand. Adding a vote now fails.

Why: since last week, Rails also updates the time on the post object in memory. It does that like a normal edit, and normal edits of readonly values are refused.

What changes: Rails sets the time in memory without that check. One line.

How likely people hit it: only apps that mark such a time as readonly, which is unusual.
