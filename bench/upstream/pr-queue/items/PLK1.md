---
id: PLK1
repo: rails/rails
kind: fix
area: "Active Record, pluck and ids on a new owner's collection"
reviewer: kamipo
branch: pluck-new-owner-keeps-unloaded-2
head: "97def3f30072fe2598cd534d0ef484fc3fc4b071"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 58372
tracker: []
depends_on: [HMT1]
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/plk1]
impact: "Unreleased 8.2 regression since 2026-08-05: pluck or ids on an unsaved record's collection, for example in a validation, hides rows inserted after the save until a reload. Wrong results without an error, also for plain has_many. One Discourse spec fails on it. Main only, no released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "97def3f30072fe2598cd534d0ef484fc3fc4b071", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 sqlite3 command-line dump tests fail, as on main", "all Active Record tests on postgresql, Ruby 4.1.0", "association, autosave, nested-attributes, calculation and strict-loading tests on trilogy with MariaDB 11.8", "bundle exec rubocop on the changed files"], skipped: ["mysql2: the gem crashes here on main too", "MySQL: no Debian package, MariaDB instead", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: Thomas approved opening this once HMT1 (rails/rails 61165) has merged. Before that: rebase onto main, rerun the tests, recheck ownership, and get Astra and Neon on the new head. 2026-12-29: found by the app-suite round of 2026-12-29 (Discourse). One commit on HMT1's 41345cb429, whose records_in_memory it uses; open it after HMT1 is merged. The discussion of 58372 (two comments, no review comments) neither intends nor mentions the loading. kamipo wrote there: 'The asymmetry (persisted owners could already see the in-memory target, but new-record owners could not) seems like a bug. Can you add a CHANGELOG entry framing it as a pluck bug fix?' 9a44e6a12f, which never loaded, was rejected: a built record saved on its own could lose its join row, and ids changed after pluck with an includes scope. Smallest version that stands alone on main: (@association.target.empty? ? @association.target : records).pluck; it passes the same tests, but a has_many :through would again ignore records built on the join model, as in 8.1."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #58372","open PRs naming null_scope?, records_in_memory, pluck, size, include?, ids_reader, read_records that change activerecord/lib/active_record/associations/association.rb, activerecord/lib/active_record/associations/collection_association.rb, activerecord/lib/active_record/associations/collection_proxy.rb, activerecord/lib/active_record/associations/has_many_through_association.rb"], hits: ["names pluck, changes its file (15 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names size, changes its file (65 open PRs name it): rails/rails#61165 (PR, open, thomasklemm): Read a `has_many :through` from the database after an empty read on a new owner","names size, changes its file (65 open PRs name it): rails/rails#61097 (PR, open, DaniG2k): Raise RecordNotFound for missing array ID on loaded inverse associations","names size, changes its file (65 open PRs name it): rails/rails#46652 (PR, open, jeffcarbs): Fix performance of CollectionAssociation replace_on_target and include","names size, changes its file (65 open PRs name it): rails/rails#56648 (PR, open, yujiteshima): Fix strict loading fixture association macro","names size, changes its file (65 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names size, changes its file (65 open PRs name it): rails/rails#58877 (PR, open, sromano): Read through associations of new records from in-memory through records","names include?, changes its file (867 open PRs name it): rails/rails#45413 (PR, open, gwincr11): Dynamic Includes","names include?, changes its file (867 open PRs name it): rails/rails#60462 (PR, open, kehra): Avoid saving nested changes of unchanged records added to has_and_belongs_to_many and has_many :through without autosave","names include?, changes its file (867 open PRs name it): rails/rails#59948 (PR, open, seanpdoyle): Detect N+1 queries in collections with `:n_plus_one_only` mode","names include?, changes its file (867 open PRs name it): rails/rails#59921 (PR, open, Kasvit): Allow `:dependent` association option to be a Proc","names include?, changes its file (867 open PRs name it): rails/rails#60584 (PR, open, danyiimp): Don't mark has_many records strict when strict loading is off"]}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "97def3f30072fe2598cd534d0ef484fc3fc4b071", date: 2026-12-29, verdict: approve, open: "an empty pluck now behaves like no read, so three cases that main's load happened to cover behave as in 8.1 again; SQLite only, no full suites by the reviewer"}
  - {reviewer: neon, orb: TU-035NMWlRkPTs4VBoF1L9gs, head: "97def3f30072fe2598cd534d0ef484fc3fc4b071", date: 2026-12-30, verdict: approve, open: "no blockers; an empty pluck skips a collection extension's own records or load_target, as on 8.1; pick on has_many :through still loads, as on main; SQLite only, no full suites by the reviewer"}
---

# Don't mark a new owner's empty collection as loaded in `pluck`

Since #58372, `pluck` on a new owner's collection reads the records in memory, and `ids` usually goes through it. That also marks an empty collection as loaded, so rows inserted after the owner is saved are missed until a reload:

```ruby
post = Post.new(title: "t", body: "b")
post.comments.pluck(:body) # => []
post.save!
Comment.insert!({ post_id: post.id, body: "inserted" })
post.comments.to_a # => [], was [comment]
```

A `pluck` in a validation or a `before_save` callback is enough. `has_many :through` and `has_and_belongs_to_many` are affected too.

This reads an empty collection without loading it. `pluck` still returns values from records built or assigned before the save, as #58372 intended. A collection with such records still stays loaded, because a read during the save could otherwise drop a record that was saved on its own before. Rows inserted after the save are still missed there.

## For Thomas

What breaks: Rails remembers whether it has already loaded a list. On main, asking an unsaved record for one column of its list sets that mark, so rows written after the save are missed until a reload. In Discourse this lets a post show an image that one of its editors may not embed.

What changes: On an empty list, `pluck` and `ids` no longer set the mark. With records already in the list it is still set, as on main.
