---
id: HMT3
repo: rails/rails
kind: fix
area: "Active Record, has_many :through of a new owner"
reviewer: kamipo
branch: has-many-through-stale-keys-5
head: "54ed8a29fbec005bd4754929977164a80e9205f0"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 60877
tracker: []
depends_on: [HMT2]
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/hmt1]
impact: "Unreleased 8.2 regression since 2026-12-26: when a new join record already has an id, a new owner's has_many :through queries by it, hides rows inserted after the save, and raises under strict loading. Found by review; no app in the round hits it. Main only, no released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "54ed8a29fbec005bd4754929977164a80e9205f0", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 sqlite3 command-line dump tests fail, as on main", "all Active Record tests on postgresql, Ruby 4.1.0", "association, autosave, nested-attributes, calculation and strict-loading tests on trilogy with MariaDB 11.8", "bundle exec rubocop on the changed files"], skipped: ["mysql2: the gem crashes here on main too", "MySQL: no Debian package, MariaDB instead", "the other Ruby versions of the CI matrix"]}
state: held
pr:
note: "2026-12-30: Thomas keeps it held, with no patch proposal on rails/rails 58877: that branch predates 60877 and lacks the method this changes. Reconsider when an app or a report hits the case. 2026-12-30: held; split from HMT2 with Thomas's approval, and opened only if he decides so. The head is HMT2's commit before the split, which holds both parts; the preset-id part is keyed_by_new_record? in read_records and its two tests, and needs its own commit on HMT2 before a review. Overlaps rails/rails 58877 (open, sromano; conflicts with main), which fixes the strict-loading half: check it first. Known limit: with query_constraints that leave out the primary key, rows already stored stay hidden until a reload, as on 8.1; main returns them. An explicit primary_key: :id reads as on main, so it still has the problem."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #60877","open PRs naming null_scope?, records_in_memory, records, size, include?, ids_reader, find_target_in_memory, read_records that change activerecord/lib/active_record/associations/association.rb, activerecord/lib/active_record/associations/collection_association.rb, activerecord/lib/active_record/associations/has_many_through_association.rb"], hits: ["references #60877: rails/rails#61165 (PR, open, thomasklemm): Check a new owner's `has_many :through` without loading it","names records, changes its file (158 open PRs name it): rails/rails#58877 (PR, open, sromano): Read through associations of new records from in-memory through records","names records, changes its file (158 open PRs name it): rails/rails#59287 (PR, open, ozamasa): Touch has_many through owners when removing associated records","names records, changes its file (158 open PRs name it): rails/rails#60584 (PR, open, danyiimp): Don't mark has_many records strict when strict loading is off","names records, changes its file (158 open PRs name it): rails/rails#58156 (PR, open, jeromedalbert): Fix duplicate records when using `create_with` and nested attributes on associations","names records, changes its file (158 open PRs name it): rails/rails#60462 (PR, open, kehra): Avoid saving nested changes of unchanged records added to has_and_belongs_to_many and has_many :through without autosave","names records, changes its file (158 open PRs name it): rails/rails#60447 (PR, open, gmcgibbon): Avoid quadratic merge when loading a collection association","names records, changes its file (158 open PRs name it): rails/rails#51397 (PR, open, casperisfine): Ignore destroyed records in CollectionAssociation#empty?","names records, changes its file (158 open PRs name it): rails/rails#57683 (PR, open, williantenfen): Touch has_many :through owner when records removed via delete_all","names records, changes its file (158 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names records, changes its file (158 open PRs name it): rails/rails#59948 (PR, open, seanpdoyle): Detect N+1 queries in collections with `:n_plus_one_only` mode","names records, changes its file (158 open PRs name it): rails/rails#60277 (PR, open, devashish10079): Refresh has_many through queries when the foreign key changes","names records, changes its file (158 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names records, changes its file (158 open PRs name it): rails/rails#59921 (PR, open, Kasvit): Allow `:dependent` association option to be a Proc","names records, changes its file (158 open PRs name it): rails/rails#42452 (PR, open, smt116): Respect the `dependent: :destroy_async` when replacing the association","names records, changes its file (158 open PRs name it): rails/rails#60932 (PR, open, yshmarov): Add an `:except` option to `attr_readonly`","names records, changes its file (158 open PRs name it): rails/rails#46652 (PR, open, jeffcarbs): Fix performance of CollectionAssociation replace_on_target and include","names records, changes its file (158 open PRs name it): rails/rails#55041 (PR, open, WelpThatWorked): Add option to defer persisting additions/removals on collection associations. Add `marked_for_deletion`.","names records, changes its file (158 open PRs name it): rails/rails#60464 (PR, open, ken3ypa): Use a set to find multiple IDs in a loaded association","names records, changes its file (158 open PRs name it): rails/rails#56857 (PR, open, eric1234): Avoid duplicate through rows during autosave on create","names records, changes its file (158 open PRs name it): rails/rails#45399 (PR, open, jonathanhefner): Refactor inversing logic of `CollectionAssociation`","names records, changes its file (158 open PRs name it): rails/rails#52060 (PR, open, Jay0921): [Fix #51817] Allow Preloaded `has_one :through` Associations to be Accessed Without Additional Database Queries","names records, changes its file (158 open PRs name it): rails/rails#45231 (PR, open, doliveirakn): Allows associations to be automatically preloadable.","names records, changes its file (158 open PRs name it): rails/rails#50389 (PR, open, joshuay03): [Fix #49520] `strict_loading` violations ignored on `has_many` with query methods","names size, changes its file (65 open PRs name it): rails/rails#61097 (PR, open, DaniG2k): Raise RecordNotFound for missing array ID on loaded inverse associations","names size, changes its file (65 open PRs name it): rails/rails#56648 (PR, open, yujiteshima): Fix strict loading fixture association macro","names include?, changes its file (867 open PRs name it): rails/rails#45413 (PR, open, gwincr11): Dynamic Includes"]}
passes: []
---

# Read new records with a primary key from memory in `has_many :through`

Since #60877, an unscoped `has_many :through` of a new owner is read from the records in memory. A new record on the way can already have a primary key, such as a UUID. Querying its associations by that key marks them as loaded before the save, so rows inserted after it are missed, and raises with strict loading:

```ruby
post = author.posts.build(id: "a-uuid", title: "t", body: "b")
author.comments.empty? # queries post.comments
```

This reads them from memory, unless they use a custom `primary_key:` or go through another association, since those rows can already be in the database. Rows already stored under a preset primary key are not read before the save, as before #60877. If `query_constraints` leave out the primary key, such rows are missed until a reload, also as before #60877.

## For Thomas

What breaks: if an unsaved record was given its id in advance, Rails already asks the database about it. Rows written after the save are then missed.

What changes: Rails no longer asks the database about a record that isn't saved yet. No app in the round hits this.
