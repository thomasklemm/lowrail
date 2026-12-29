---
id: HMT1
repo: rails/rails
kind: fix
area: "Active Record, has_many :through of a new owner"
reviewer: kamipo
branch: has-many-through-empty-read
head: "124d3465de19a87e4da70d471056f5e22b28511e"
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
state: ready
pr: 61165
note: "2026-12-29: found by the app-suite round of 2026-12-29 (Spree). Built on main 71e53a6a1e; pushed to the fork only. The same effect of pluck and ids (cdbac993d) is recorded in bench/upstream/hmt1, not fixed: no app hits it so far. A has_one :through inside a nested chain still stays nil after the read; also recorded there. The fork branch has-many-through-empty-read-on-new-owner is a rejected version. kamipo changes this file often, so check main and open PRs again before opening."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #60877","open PRs naming records_in_memory, size, include?, ids_reader, read_records that change activerecord/lib/active_record/associations/collection_association.rb, activerecord/lib/active_record/associations/has_many_through_association.rb"], hits: ["names size, changes its file (64 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names size, changes its file (64 open PRs name it): rails/rails#61097 (PR, open, DaniG2k): Raise RecordNotFound for missing array ID on loaded inverse associations","names size, changes its file (64 open PRs name it): rails/rails#46652 (PR, open, jeffcarbs): Fix performance of CollectionAssociation replace_on_target and include","names size, changes its file (64 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names size, changes its file (64 open PRs name it): rails/rails#58877 (PR, open, sromano): Read through associations of new records from in-memory through records","names include?, changes its file (867 open PRs name it): rails/rails#60462 (PR, open, kehra): Avoid saving nested changes of unchanged records added to has_and_belongs_to_many and has_many :through without autosave","names include?, changes its file (867 open PRs name it): rails/rails#59921 (PR, open, Kasvit): Allow `:dependent` association option to be a Proc"]}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "124d3465de19a87e4da70d471056f5e22b28511e", date: 2026-12-29, verdict: approve, open: "no must-fixes; no full adapter or Spree rerun by the reviewer"}
  - {reviewer: thomas, head: "124d3465de19a87e4da70d471056f5e22b28511e", date: 2026-12-29, verdict: approve, open: "saw the diff excerpt, commit link and PR text; asked to open it"}
---

# Read a `has_many :through` from the database after an empty read on a new owner

Since #60877, an unscoped `has_many :through` of a new owner is read from the records in memory. `size`, `empty?`, `include?` and the ids reader load the association to do so, and when it is empty it stays marked as loaded after the owner is saved:

```ruby
post = Post.new(title: "t", body: "b")
post.person_ids # => []
post.save!
Reader.insert!({ post_id: post.id, person_id: person.id })
post.people.to_a # => [], was [person]
```

A validation that checks the ids of an unsaved record is enough to cause this. `has_and_belongs_to_many` is affected too, and so is the intermediate collection that a nested `has_many :through` goes through.

Leave an empty collection unloaded when checking its size, membership or the ids reader. Keep the existing behavior for records added directly and for explicit loads such as `to_a`.

## For Thomas

What breaks: Rails remembers whether it has already loaded an association. On main, asking an unsaved record "is this list empty?" sets that mark. After the save, rows written straight to the join table are missed until reload, because Rails believes it has already looked.

What changes: These checks no longer mark an empty collection as loaded. After saving, the next read can see inserted rows. Explicit loads and collections with records added directly keep their current behavior, so a read during autosave cannot drop those records.
