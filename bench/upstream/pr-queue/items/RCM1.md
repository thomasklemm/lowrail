---
id: RCM1
repo: rails/rails
kind: fix
area: "Active Record, attribute methods"
reviewer:
branch: attribute-overrides-after-reset
head: "bec262757567db59e354c538a3a71a60a1fbe8b6"
base: main
built_on: "b5516ad574"
introduced_by: 58469
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression since 2026-08-12: a record that is in use while reset_column_information runs loses every attribute override that calls super, so reading, assigning, update! and as_json raise NoMethodError until another record of the class is instantiated. The same after attribute, enum, normalizes, encrypts, serialize, store or attr_readonly on a loaded model. Ordinary code: a migration or a spec that keeps a record across the reset, and an app that declares attributes at runtime. No public app confirmed to hit it."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "bec262757567db59e354c538a3a71a60a1fbe8b6", ran: ["bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11671 runs, 0 failures, 4 errors because this machine has no sqlite3 command", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: held
note: "2026-12-30: Held behind 61198. Once it merges, the reset could use its expire_attribute_methods, which needs none of this change; a reader of a removed column would then stay until the methods are regenerated. SAR1's kind of mistake, found by calling every macro on a loaded model on 8-1-stable and main. SAR1 stopped store_accessor from removing the methods; this keeps the records working whatever removes them. 4d2b531e8 removed method_missing on purpose, as a leftover of the 6.1 Marshal format and for speed, and deleted the test of an override that calls super; its message doesn't mention reset_column_information. Recorded, not built: dup of a record in use during a reset that adds a column raises KeyError on main (df35e13ce8, unreleased); 8.1 returns a copy with nil for the column. Reading the new column on such a record is nil on 8.1 and NoMethodError on main; writing it never worked."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #58469","open PRs naming method_missing that change activerecord/lib/active_record/attribute_methods.rb"], hits: ["61198 by kamipo, open: keeps the methods until they are regenerated for attribute and enum, not for reset_column_information or attr_readonly"]}
passes:
  - {reviewer: astra, orb: TU-035Nnm90py2BzXHSkPBpXg, head: "bec262757567db59e354c538a3a71a60a1fbe8b6", date: 2026-12-30, verdict: changes, open: "dynamic reads get slower (about 1.0 to 1.6 us), overrides on a singleton or through extend are missed, a race can give NameError; overlaps with 61198"}
---

# Let attribute overrides call `super` after `reset_column_information`

```ruby
class User < ActiveRecord::Base
  def name = super.presence || "Anonymous"
end

user = User.first
User.reset_column_information
user.name # => NoMethodError: super: no superclass method 'name'
```

`reset_column_information` removes the generated attribute methods until the next record is instantiated, so a migration or test that keeps using a record breaks. Declaring an attribute, an enum or a readonly attribute on a loaded model does the same.

On 8.1, `method_missing` defined the methods again. #58469 removed it as a workaround for old Marshal formats.

Bring it back for methods the model overrides. Virtual attributes and undefined methods, which #58469 made faster, still skip it.

## For Thomas

What breaks: many apps override a reader, for example to show "Anonymous" for an empty name. If code loads a user, then tells Rails to re-read the table's columns, as migrations do, that user's name raises an error. So does saving the user if a writer is overridden.

Why: Rails throws its generated methods away on a reset and makes them again when the next record is created. Rails 8.1 also made them when an old record needed them. Main dropped that in August.

What changes: Rails makes them again when an overridden method needs them. Other calls stay as fast as main made them.

How likely people hit it: in migrations and tests that keep a record across the reset, and in apps that add attributes while running. Most code loads its records after the reset and is fine.
