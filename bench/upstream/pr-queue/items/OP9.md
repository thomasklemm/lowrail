---
id: OP9
repo: rails/rails
kind: fix
area: "Active Record, attribute methods defined before the schema is loaded"
reviewer: tenderlove
branch: define-attribute-method-before-schema
head: "8cbc2c8f669307fac57976e4a2a9d37faf40f55d"
base: main
built_on: "164bb7cc93cc1bd356c16fc455a71142af20aed3"
introduced_by: 59141
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/op9]
impact: "Unreleased 8.2 regression since 2026-11-11: define_attribute_method in a class body raises when the table doesn't exist yet or the class is abstract. OpenProject can't create its database on main. No released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "8cbc2c8f669307fac57976e4a2a9d37faf40f55d", ran: ["attribute methods, attributes, dirty, enum, store and inheritance tests on sqlite3_mem, Ruby 4.1.0, also merged with rails/rails 61198: no failures", "bundle exec rubocop on the changed files"], skipped: ["MySQL and MariaDB", "the other Ruby versions of the CI matrix"]}
state: held
pr:
note: "2026-12-30: built at the coordinator's request; Thomas decides whether to open it. Requiring the slot was deliberate (d74214f745's message names define_attribute_method before the schema is loaded), so don't call it an oversight. Differs from main on an existing table with an explicit or nil primary key: an unknown name is accepted until the schema loads, as on 8.1. rails/rails 61198 (open, kamipo) changes the same file and merges cleanly."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59141","open PRs naming define_attribute_method_proxy, attribute_slot, define_method_attribute, define_method_attribute= that change activerecord/lib/active_record/attribute_methods.rb, activerecord/lib/active_record/attribute_methods/read.rb, activerecord/lib/active_record/attribute_methods/write.rb"], hits: ["references #59141: ruby/ruby#19434 (PR, open, tenderlove): ZJIT: Inline Array#fetch"]}
passes: []
---

# Define attribute methods before the table exists again

Calling `define_attribute_method` in the body of a model raises if its table doesn't exist yet, or if the class is abstract:

```ruby
class Meeting < ActiveRecord::Base
  attribute :start_date, :string
  define_attribute_method :start_date
  # => ActiveRecord::StatementInvalid: Could not find table 'meetings'
end
```

OpenProject does this in a class it loads at boot, so it can't create its database.

Since d74214f745 (#59141), the methods need the attribute's slot, so defining them loads the schema. Accessors can be defined by name since then, so this does that while the schema isn't loaded. Methods defined one at a time before the others are already defined by name when the table exists, and all other methods still use slots.

A name that isn't an attribute still raises `ArgumentError` once the schema is loaded. Before that it can't be checked, so its methods are defined, as in 8.1.

## For Thomas

What breaks: an app that defines attribute methods inside a model can't start before its database tables exist. OpenProject can't even create its database.

What changes: Rails defines these methods without looking at the database, as 8.1 does. Models that don't do this keep the new, faster methods.
