---
id: OP9
repo: rails/rails
kind: fix
area: "Active Record, attribute methods defined before the schema is loaded"
reviewer: tenderlove
branch: define-attribute-method-before-schema-4
head: "7098b890b4d3303873b44c9411de45a20a0b9080"
base: main
built_on: "164bb7cc93cc1bd356c16fc455a71142af20aed3"
introduced_by: 59141
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/op9]
impact: "Unreleased 8.2 regression since 2026-11-11: define_attribute_method in a class body raises when the table doesn't exist yet or the class is abstract without one. OpenProject can't create its database on main. No released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "7098b890b4d3303873b44c9411de45a20a0b9080", ran: ["attribute, dirty, enum, store, inheritance and readonly tests on trilogy with MariaDB, run by the coordinator on d9cb6f1baa, the same tree: 627 runs, 0 failures, 4 skips", "all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 tests that need the sqlite3 program fail, as on main", "all Active Record tests on postgresql, Ruby 4.1.0: no failures", "attribute methods, attributes, dirty, enum, store and inheritance tests on sqlite3_mem, Ruby 4.1.0, also merged with rails/rails 61198: no failures", "bundle exec rubocop on the changed files"], skipped: ["MySQL itself and mysql2", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61221
note: "2026-12-30: built at the coordinator's request; Thomas decides whether to open it. Requiring the slot was deliberate (d74214f745's message names define_attribute_method before the schema is loaded), so don't call it an oversight. Differs from main on an existing table with an explicit or nil primary key: an unknown name is accepted until the schema loads, as on 8.1. rails/rails 61198 (open, kamipo) changes the same file and merges cleanly."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59141","open PRs naming define_attribute_method_proxy, attribute_slot, define_method_attribute, define_method_attribute= that change activerecord/lib/active_record/attribute_methods.rb, activerecord/lib/active_record/attribute_methods/read.rb, activerecord/lib/active_record/attribute_methods/write.rb"], hits: ["references #59141: ruby/ruby#19434 (PR, open, tenderlove): ZJIT: Inline Array#fetch"]}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "7098b890b4d3303873b44c9411de45a20a0b9080", date: 2026-12-30, verdict: approve, open: "no outstanding findings; same parent and tree as d9cb6f1baa"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "d9cb6f1baa58aaef569961f0762fdfa4d75a02b4", date: 2026-12-30, verdict: nits, open: "approval holds; the message missed inherited primary keys, now the reviewer's sentence in 7098b890b4, the same tree"}
  - {reviewer: neon, orb: TU-035NfZvjUh5FppDBAcSOKm, head: "d9cb6f1baa58aaef569961f0762fdfa4d75a02b4", date: 2026-12-30, verdict: approve, open: "declining the race is right: main raises there too and its window is wider; same optional nit on primary_key"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "46984ad5841b76cec202b3ef321e6b33eaeb887e", date: 2026-12-30, verdict: approve, open: "no findings; found the double schema check of 8cbc2c8f66; targeted SQLite probes also merged with 61198, no full suites by the reviewer"}
  - {reviewer: neon, orb: TU-035NfZvjUh5FppDBAcSOKm, head: "46984ad5841b76cec202b3ef321e6b33eaeb887e", date: 2026-12-30, verdict: changes, open: "message overclaimed: with no database at all 8.1 raises too, and the primary key lookup loads the schema; reworded in d9cb6f1baa, the same tree. Declined: a race with another thread changing the model's table, where main loads the schema too. Found RDO1"}
  - {reviewer: thomas, head: "7098b890b4d3303873b44c9411de45a20a0b9080", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link and the recommendation; asked to open it"}
---

# Define attribute methods before the table exists again

Calling `define_attribute_method` in the body of a model raises if its table doesn't exist yet, or if the class is abstract and has none:

```ruby
class Meeting < ActiveRecord::Base
  attribute :start_date, :string
  define_attribute_method :start_date
  # => ActiveRecord::StatementInvalid: Could not find table 'meetings'
end
```

An app that loads such a class at boot can't run the migration that creates the table. OpenProject can't even create its database, because it boots with a stand-in adapter that has no tables.

Since d74214f745 (#59141), the methods need the attribute's slot, so defining them loads the schema. Accessors can be defined by name since then, so this does that while the schema isn't loaded. Methods defined one at a time before the model has generated the others already use names, and the others still use slots.

Defining a reader for a name that isn't an attribute still raises `ArgumentError` if the schema is loaded. When the table exists, inferring the primary key from the table loads the schema. Until the schema is loaded such a name is accepted, as in 8.1.

## For Thomas

What breaks: an app that defines attribute methods inside a model can't start before its database tables exist. OpenProject can't even create its database.

What changes: Rails defines these methods without looking at the database, as 8.1 does. Models that don't do this keep the new, faster methods.

It isn't exact in three cases:

* A misspelled attribute name is accepted if Rails hasn't read the table yet, and is never checked again. 8.1 accepts it too; main raises an error.
* If a model names its primary key itself and its column information is reset, methods defined one at a time use the slower form. The values are the same.
* If an abstract class defines a method early and gets another attribute after a model based on it was used, an override that calls `super` fails. 8.1 works there; main already fails when the class is defined.
