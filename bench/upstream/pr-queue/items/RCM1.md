---
id: RCM1
repo: rails/rails
kind: fix
area: "Active Record, attribute methods"
reviewer:
branch: attribute-overrides-after-reset-3
head: "3680c55a70dd47945097144bbf129110b6824dc7"
base: main
built_on: "cf3c55ca18"
introduced_by: 58469
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression since 2026-08-12: a record that is in use while reset_column_information runs raises NoMethodError for every attribute override that calls super and for alias_attribute, until another record of the class is instantiated. Ordinary code: a migration or a spec that keeps a record across the reset. No public app confirmed to hit it."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "3680c55a70dd47945097144bbf129110b6824dc7", ran: ["bundle exec rake test:sqlite3_mem in activerecord, Ruby 4.1.0: 11342 runs, 0 failures, 4 errors because this machine has no sqlite3 command", "attributes_test.rb with the lib of main: the new test fails", "bundle exec rubocop on the changed files"], skipped: ["PostgreSQL and MySQL", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61271
note: "2026-12-30: rebuilt on expire_attribute_methods, which 61198 (kamipo, merged) added for declared attributes; one line now. The first design, method_missing for overrides (bec2627575), is dropped. attr_readonly was in 8a2737bb1f and came out: expired writers let a persisted record assign the readonly attribute. Not fixed: a plain writer already does that on main right after attr_readonly on a loaded model, where 8.1 raises ReadonlyAttributeError. Known and older than this change: a slot writer that is captured or running while the column order changes writes another column; main does it for one captured before the reset, this also for one captured after it. No ordinary call found by either reviewer; 48M concurrent writes gave none. Opus: reloading before expiring would close it, as a change of its own. Not built: dup of a record in use raises KeyError once a reset adds a column (8.1 gives nil); records cached with format 7.1 are not affected."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #58469","open PRs naming method_missing that change activerecord/lib/active_record/attribute_methods.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nnm90py2BzXHSkPBpXg, head: "bec262757567db59e354c538a3a71a60a1fbe8b6", date: 2026-12-30, verdict: changes, open: "dynamic reads get slower (about 1.0 to 1.6 us), overrides on a singleton or through extend are missed, a race can give NameError; overlaps with 61198"}
  - {reviewer: astra, orb: TU-035Nq0YsVgooDmTfhUp6wp, head: "8a2737bb1f679301df6b1adf1d0750e488bb6919", date: 2026-12-30, verdict: changes, open: "attr_readonly kept writers without the check, taken out; a captured slot writer can write another column, older than this change"}
  - {reviewer: astra, orb: TU-035Nq0YsVgooDmTfhUp6wp, head: "3680c55a70dd47945097144bbf129110b6824dc7", date: 2026-12-30, verdict: approve, open: "no blockers; the slot writer is a separate problem"}
  - {reviewer: opus, orb: TU-035Nq0bFJVr1KmC09fzIe8, head: "3680c55a70dd47945097144bbf129110b6824dc7", date: 2026-12-30, verdict: approve, open: "no blockers; optional: reload before expiring, and name alias_attribute in the text, which the body does"}
  - {reviewer: thomas, head: "3680c55a70dd47945097144bbf129110b6824dc7", date: 2026-12-30, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new test with and without the fix and compared with 8.1"}
---

# Keep attribute methods after `reset_column_information`

```ruby
class User < ActiveRecord::Base
  def name = super.presence || "Anonymous"
end

user = User.first
User.reset_column_information
user.name # => NoMethodError: super: no superclass method 'name'
```

`reset_column_information` removes the attribute methods until the next record is instantiated. A migration or a test that keeps using a record loses them: plain attributes fall back to `method_missing`, but an override calling `super` and an `alias_attribute` raise. In 8.1, `method_missing` generated the methods again, until #58469.

#61198 fixed this for declared attributes. Expire the methods here as well.

## For Thomas

What breaks: many apps override a reader, for example to show "Anonymous" for an empty name. If code loads a user, then tells Rails to re-read the table's columns, as migrations do, that user's name raises an error.

Why: Rails throws its generated methods away on a reset and makes them again when the next record is created.

What changes: Rails keeps the old methods until it makes the new ones. One line; kamipo built the mechanism today for a similar case.

How likely people hit it: in migrations and tests that keep a record across the reset. Most code loads its records after the reset and is fine.
