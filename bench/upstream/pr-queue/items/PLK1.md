---
id: PLK1
repo: rails/rails
kind: fix
area: "Active Record, pluck and ids on a new owner's collection"
reviewer: kamipo
branch: pluck-new-owner-keeps-unloaded-3
head: "5acc4294f3cc1a46278d3244b64233ad2aeee0a1"
base: main
built_on: "4142bf185ab19004fc121f8762ed7c8c765d5ac0"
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
ci: {head: "5acc4294f3cc1a46278d3244b64233ad2aeee0a1", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 sqlite3 command-line dump tests fail, as on main", "bundle exec rubocop on the changed files"], skipped: ["postgresql and trilogy with MariaDB: passed on 97def3f300, the same patch before the rebase, not rerun", "mysql2: the gem crashes here on main too", "MySQL: no Debian package, MariaDB instead", "the other Ruby versions of the CI matrix"]}
state: merged
merged_head: "abc504cf03"
pr: 61185
note: "2026-12-30: merged with a maintainer commit on top (abc504cf03): the condition moved into CollectionAssociation#pluck_in_memory, shared with the has_many :through ids reader. Same rule as ours, read, not rerun. 2026-12-30: HMT1 merged as 4142bf185a without changes; this patch is rebased onto it unchanged as 5acc4294f3 and also passes the association tests merged with the other of HMT2 and PLK1. 2026-12-30: Thomas approved opening this once HMT1 (rails/rails 61165) has merged. Before that: rebase onto main, rerun the tests, recheck ownership, and get Astra and Neon on the new head. 2026-12-29: found by the app-suite round of 2026-12-29 (Discourse). One commit on HMT1's 41345cb429, whose records_in_memory it uses; open it after HMT1 is merged. The discussion of 58372 (two comments, no review comments) neither intends nor mentions the loading. kamipo wrote there: 'The asymmetry (persisted owners could already see the in-memory target, but new-record owners could not) seems like a bug. Can you add a CHANGELOG entry framing it as a pluck bug fix?' 9a44e6a12f, which never loaded, was rejected: a built record saved on its own could lose its join row, and ids changed after pluck with an includes scope. Smallest version that stands alone on main: (@association.target.empty? ? @association.target : records).pluck; it passes the same tests, but a has_many :through would again ignore records built on the join model, as in 8.1."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #58372","open PRs naming pluck that change activerecord/lib/active_record/associations/collection_proxy.rb"], hits: []}
passes:
  - {reviewer: thomas, head: "5acc4294f3cc1a46278d3244b64233ad2aeee0a1", date: 2026-12-30, verdict: approve, open: "approved opening after the HMT1 merge, given links to the item and the commit before the rebase (same patch); no separate review of this head recorded"}
  - {reviewer: neon, orb: TU-035NX7dFaO18ziX5aBjTCd, head: "5acc4294f3cc1a46278d3244b64233ad2aeee0a1", date: 2026-12-30, verdict: approve, open: "no blockers; optional test left out: pluck on a has_many :through with a record built on the join model, which no test would miss if target replaced records_in_memory; SQLite only, no full suite by the reviewer"}
  - {reviewer: astra, orb: TU-035NX7b1kVOYBOyzP2J8Tj, head: "5acc4294f3cc1a46278d3244b64233ad2aeee0a1", date: 2026-12-30, verdict: approve, open: "no findings on code, tests or text; also tested merged with the other item; SQLite only, no full suites by the reviewer"}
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
