---
id: HMT1
repo: rails/rails
kind: fix
area: "Active Record, has_many :through of a new owner"
reviewer: kamipo
branch: has-many-through-empty-read-on-new-owner
head: "7ae5916c559053c4ea6a430a39ced7454ec14e49"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 60877
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/hmt1]
impact: "Unreleased 8.2 regression since 2026-12-26: checking an empty has_many :through or has_and_belongs_to_many on a new record, for example in a validation, leaves it empty after the save even when join rows were inserted. Wrong results without an error. Two Spree specs fail on it. Main only, no released Rails version."
rank:
risky: false
state: in-review
pr:
note: "2026-12-29: found by the app-suite round of 2026-12-29 (Spree). Built on main 71e53a6a1e; pushed to the fork only. The same effect of pluck and ids (cdbac993d) is recorded in bench/upstream/hmt1, not fixed: no app hits it so far. kamipo changes this file often, so check main and open PRs again before opening."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #60877","open PRs naming records_in_memory, records, size, include?, ids_reader, read_records that change activerecord/lib/active_record/associations/collection_association.rb, activerecord/lib/active_record/associations/has_many_through_association.rb"], hits: ["names records, changes its file (157 open PRs name it): rails/rails#58877 (PR, open, sromano): Read through associations of new records from in-memory through records","names records, changes its file (157 open PRs name it): rails/rails#59287 (PR, open, ozamasa): Touch has_many through owners when removing associated records","names records, changes its file (157 open PRs name it): rails/rails#60462 (PR, open, kehra): Avoid saving nested changes of unchanged records added to has_and_belongs_to_many and has_many :through without autosave","names records, changes its file (157 open PRs name it): rails/rails#60447 (PR, open, gmcgibbon): Avoid quadratic merge when loading a collection association","names records, changes its file (157 open PRs name it): rails/rails#51397 (PR, open, casperisfine): Ignore destroyed records in CollectionAssociation#empty?","names records, changes its file (157 open PRs name it): rails/rails#57683 (PR, open, williantenfen): Touch has_many :through owner when records removed via delete_all","names records, changes its file (157 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names records, changes its file (157 open PRs name it): rails/rails#60277 (PR, open, devashish10079): Refresh has_many through queries when the foreign key changes","names records, changes its file (157 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names records, changes its file (157 open PRs name it): rails/rails#59921 (PR, open, Kasvit): Allow `:dependent` association option to be a Proc","names records, changes its file (157 open PRs name it): rails/rails#42452 (PR, open, smt116): Respect the `dependent: :destroy_async` when replacing the association","names records, changes its file (157 open PRs name it): rails/rails#60932 (PR, open, yshmarov): Add an `:except` option to `attr_readonly`","names records, changes its file (157 open PRs name it): rails/rails#46652 (PR, open, jeffcarbs): Fix performance of CollectionAssociation replace_on_target and include","names records, changes its file (157 open PRs name it): rails/rails#55041 (PR, open, WelpThatWorked): Add option to defer persisting additions/removals on collection associations. Add `marked_for_deletion`.","names records, changes its file (157 open PRs name it): rails/rails#60464 (PR, open, ken3ypa): Use a set to find multiple IDs in a loaded association","names records, changes its file (157 open PRs name it): rails/rails#56857 (PR, open, eric1234): Avoid duplicate through rows during autosave on create","names records, changes its file (157 open PRs name it): rails/rails#45399 (PR, open, jonathanhefner): Refactor inversing logic of `CollectionAssociation`","names records, changes its file (157 open PRs name it): rails/rails#52060 (PR, open, Jay0921): [Fix #51817] Allow Preloaded `has_one :through` Associations to be Accessed Without Additional Database Queries","names records, changes its file (157 open PRs name it): rails/rails#45231 (PR, open, doliveirakn): Allows associations to be automatically preloadable.","names size, changes its file (64 open PRs name it): rails/rails#61097 (PR, open, DaniG2k): Raise RecordNotFound for missing array ID on loaded inverse associations"]}
passes: []
---

# Read a `has_many :through` from the database after an empty read on a new owner

Since #60877, a `has_many :through` of a new owner is read from the records in memory. `size`, `empty?`, `include?` and the ids reader load the association to do so, and when it is empty it stays marked as loaded after the owner is saved:

```ruby
post = Post.new(title: "Hello")
post.person_ids # => []
post.save!
Reader.insert!({ post_id: post.id, person_id: person.id })
post.people.to_a # => [], was [person]
```

A validation that checks the ids of an unsaved record is enough to cause this. `has_and_belongs_to_many` is affected too, and so is the association that a nested `has_many :through` goes through.

This change finds the records in memory without marking an association as loaded. `to_a` still loads the association, as in 8.1.

## For Thomas

What breaks: Rails remembers whether it has already loaded an association. On main, asking an unsaved record "is this list empty?" sets that mark. After the save, rows written straight to the join table are never seen, because Rails believes it has already looked.

What changes: the questions that only need the records in memory now look at them without setting the mark. Loading the list with `to_a` still sets it, as it did in 8.1.

Why it is safe: the answers for an unsaved record are the same as on main. After the save, the association is read from the database, as in 8.1. In one case that is a query 8.1 did not make: when a record was built and the ids were then read before the save.
