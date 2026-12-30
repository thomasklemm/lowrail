---
id: HMT2
repo: rails/rails
kind: fix
area: "Active Record, has_many :through of a new owner"
reviewer: kamipo
branch: has-many-through-stale-belongs-to-2
head: "45c6584cffa41e78fc6bb37463f99c5fd290f0cf"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 60877
tracker: []
depends_on: [HMT1]
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/hmt1]
impact: "Unreleased 8.2 regression since 2026-12-26: a new record's has_many :through raises NoMethodError when a built join record's polymorphic type was cleared, and returns the old rows when a belongs_to key on the way was cleared or changed. Found by review; no app in the round hits it. Main only, no released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "45c6584cffa41e78fc6bb37463f99c5fd290f0cf", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 sqlite3 command-line dump tests fail, as on main", "all Active Record tests on postgresql, Ruby 4.1.0", "association, autosave, nested-attributes, calculation and strict-loading tests on trilogy with MariaDB 11.8", "bundle exec rubocop on the changed files"], skipped: ["mysql2: the gem crashes here on main too", "MySQL: no Debian package, MariaDB instead", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: Thomas approved opening this once HMT1 (rails/rails 61165) has merged. Before that: rebase onto main, rerun the tests, recheck ownership, and get Astra and Neon on the new head. 2026-12-30: Thomas approved splitting this item: it keeps the stale associations, and preset ids are HMT3, held. One commit on HMT1's 41345cb429, on the fork only; open it after HMT1 is merged. Each of its four tests fails without the change, and each of the two lines is needed. Passes for other heads are for the commit before the split, 54ed8a29f, and its rejected versions (bench/upstream/hmt1/README.md). A changed key on a strict-loading join record now raises where 8.1 and main do not (strict_changed_key.rb, strict_which_record.rb). Several changed keys still load one query each on the first read, as on main. rails/rails 58877 (open, sromano) also fixes the cleared belongs_to, and conflicts with main. Still as on main: comment.people.to_a; comment.post = nil; comment.person_ids keeps the old people; rails/rails 60277 (open, conflicts with main) addresses a changed key in that reader, and none of the cases here."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #60877","open PRs naming null_scope?, records_in_memory, records, size, include?, ids_reader, find_target_in_memory, read_records that change activerecord/lib/active_record/associations/association.rb, activerecord/lib/active_record/associations/collection_association.rb, activerecord/lib/active_record/associations/has_many_through_association.rb"], hits: ["references #60877: rails/rails#61165 (PR, open, thomasklemm): Check a new owner's `has_many :through` without loading it","names records, changes its file (157 open PRs name it): rails/rails#58877 (PR, open, sromano): Read through associations of new records from in-memory through records","names records, changes its file (157 open PRs name it): rails/rails#59287 (PR, open, ozamasa): Touch has_many through owners when removing associated records","names records, changes its file (157 open PRs name it): rails/rails#60584 (PR, open, danyiimp): Don't mark has_many records strict when strict loading is off","names records, changes its file (157 open PRs name it): rails/rails#58156 (PR, open, jeromedalbert): Fix duplicate records when using `create_with` and nested attributes on associations","names records, changes its file (157 open PRs name it): rails/rails#60462 (PR, open, kehra): Avoid saving nested changes of unchanged records added to has_and_belongs_to_many and has_many :through without autosave","names records, changes its file (157 open PRs name it): rails/rails#60447 (PR, open, gmcgibbon): Avoid quadratic merge when loading a collection association","names records, changes its file (157 open PRs name it): rails/rails#51397 (PR, open, casperisfine): Ignore destroyed records in CollectionAssociation#empty?","names records, changes its file (157 open PRs name it): rails/rails#57683 (PR, open, williantenfen): Touch has_many :through owner when records removed via delete_all","names records, changes its file (157 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names records, changes its file (157 open PRs name it): rails/rails#59948 (PR, open, seanpdoyle): Detect N+1 queries in collections with `:n_plus_one_only` mode","names records, changes its file (157 open PRs name it): rails/rails#60277 (PR, open, devashish10079): Refresh has_many through queries when the foreign key changes","names records, changes its file (157 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names records, changes its file (157 open PRs name it): rails/rails#59921 (PR, open, Kasvit): Allow `:dependent` association option to be a Proc","names records, changes its file (157 open PRs name it): rails/rails#42452 (PR, open, smt116): Respect the `dependent: :destroy_async` when replacing the association","names records, changes its file (157 open PRs name it): rails/rails#60932 (PR, open, yshmarov): Add an `:except` option to `attr_readonly`","names records, changes its file (157 open PRs name it): rails/rails#46652 (PR, open, jeffcarbs): Fix performance of CollectionAssociation replace_on_target and include","names records, changes its file (157 open PRs name it): rails/rails#55041 (PR, open, WelpThatWorked): Add option to defer persisting additions/removals on collection associations. Add `marked_for_deletion`.","names records, changes its file (157 open PRs name it): rails/rails#60464 (PR, open, ken3ypa): Use a set to find multiple IDs in a loaded association","names records, changes its file (157 open PRs name it): rails/rails#56857 (PR, open, eric1234): Avoid duplicate through rows during autosave on create","names records, changes its file (157 open PRs name it): rails/rails#45399 (PR, open, jonathanhefner): Refactor inversing logic of `CollectionAssociation`","names records, changes its file (157 open PRs name it): rails/rails#52060 (PR, open, Jay0921): [Fix #51817] Allow Preloaded `has_one :through` Associations to be Accessed Without Additional Database Queries","names records, changes its file (157 open PRs name it): rails/rails#45231 (PR, open, doliveirakn): Allows associations to be automatically preloadable.","names records, changes its file (157 open PRs name it): rails/rails#50389 (PR, open, joshuay03): [Fix #49520] `strict_loading` violations ignored on `has_many` with query methods","names size, changes its file (67 open PRs name it): rails/rails#61180 (PR, open, rails-bot): Revert unreleased backports on 8-0-stable","names size, changes its file (67 open PRs name it): rails/rails#61179 (PR, open, rails-bot): Revert unreleased backports on 8-1-stable","names size, changes its file (67 open PRs name it): rails/rails#61097 (PR, open, DaniG2k): Raise RecordNotFound for missing array ID on loaded inverse associations","names size, changes its file (67 open PRs name it): rails/rails#56648 (PR, open, yujiteshima): Fix strict loading fixture association macro","names include?, changes its file (867 open PRs name it): rails/rails#45413 (PR, open, gwincr11): Dynamic Includes"]}
passes:
  - {reviewer: neon, orb: TU-035NMgPEr1hEJ63VbCGWvX, head: "45c6584cffa41e78fc6bb37463f99c5fd290f0cf", date: 2026-12-30, verdict: approve, open: "no findings; strict loading checked in both modes against 8.1 and the parent; SQLite only, no full suites by the reviewer"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "45c6584cffa41e78fc6bb37463f99c5fd290f0cf", date: 2026-12-30, verdict: approve, open: "no findings; same tree as b2b74af85, whose SQLite result it reuses; no full suites by the reviewer"}
  - {reviewer: neon, orb: TU-035NMgPEr1hEJ63VbCGWvX, head: "b2b74af85cd9f2f4a51ec86eae57e920461dcf91", date: 2026-12-30, verdict: approve, open: "no blockers; same tree as the next head, whose text is corrected; SQLite only, no full suites by the reviewer"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "b2b74af85cd9f2f4a51ec86eae57e920461dcf91", date: 2026-12-30, verdict: approve, open: "code and tests approved; two wording corrections, applied in the next head with the same tree; SQLite only, no full suites by the reviewer"}
  - {reviewer: neon, orb: TU-035NMgPEr1hEJ63VbCGWvX, head: "54ed8a29fbec005bd4754929977164a80e9205f0", date: 2026-12-30, verdict: approve, open: "no blockers; a model whose query_constraints leave out its primary key still loses existing rows until a reload, as on 8.1, and an explicit primary_key: :id reads as on main; SQLite only, no full suites by the reviewer"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "54ed8a29fbec005bd4754929977164a80e9205f0", date: 2026-12-30, verdict: approve, open: "disclose that a changed key on a strict-loading join record now raises; optional: assert a held collection's count in the nested test; SQLite only, no full suites by the reviewer"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "bbb18f61bbf822792fd9cdafbd37b712c40c5a5d", date: 2026-12-30, verdict: changes, open: "existing rows of a custom primary_key: stay hidden after the save; reproduced and fixed in 54ed8a29f"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "81272a26eef490db7ad1875dbc5b1977088d2f27", date: 2026-12-29, verdict: approve, open: "superseded head; keep the preset-id case; wording: the example needs to_a, and rows already stored under a preset id still differ from a direct read, as on 8.1; both in the body"}
  - {reviewer: neon, orb: TU-035NMgPEr1hEJ63VbCGWvX, head: "81272a26eef490db7ad1875dbc5b1977088d2f27", date: 2026-12-30, verdict: changes, open: "the reset keeps the cached scope, so a reader can return the old record; reproduced and fixed in bbb18f61b"}
---

# Reset stale associations in a new owner's `has_many :through`

Since #60877, an unscoped `has_many :through` of a new owner is read from the records in memory. A `belongs_to` whose key was cleared or changed can still give its old record there, or raise when a polymorphic type was cleared:

```ruby
tagging = tag.taggings.build(taggable: post)
tagging.taggable_type = nil
tag.tagged_posts.to_a # => NoMethodError, was []

detail = MemberDetail.new(organization: organization)
detail.organization_id = nil
detail.organization_member_details.to_a # => the old organization's details, was []
```

This calls the reader of a stale association first, which reloads it. On a strict-loading join record, a changed key therefore raises, as reading its `belongs_to` does.

## For Thomas

What breaks: Rails can reach one list through another, such as a member's colleagues through the organization. On main, an unsaved record still shows the old organization's list after the organization was cleared, and one variant raises an error.

What changes: Rails drops the outdated record before it reads on. No app in the round hits this; the review of HMT1 found it.
