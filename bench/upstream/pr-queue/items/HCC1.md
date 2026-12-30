---
id: HCC1
repo: rails/rails
kind: fix
area: "Active Record, counter cache of a new owner"
reviewer: kamipo
branch: has-many-counter-cache-empty-counter
head: "774bc87b3bfbcdb29d4490718f610555711975a6"
base: main
built_on: "acf5ef6405"
introduced_by: 60877
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/hcc1, bench/upstream/merge_hunt_2026_12_30/probes.tar.xz]
impact: "Unreleased 8.2 regression since 2026-12-26: on a new record, assigning a has_many :through after building its join records raises when the join model counter-caches the owner. 8.1 saved, but kept the built join record. No app confirmed to hit it. delete and clear on a new owner already raise on 8.1; the fix covers them while the owner's count is zero."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "774bc87b3bfbcdb29d4490718f610555711975a6", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: 10989 runs, 0 failures", "all Active Record tests on PostgreSQL 17: 12730 runs, 0 failures", "nine association, counter cache and where files on trilogy with MariaDB, merged with the other fix: 1,210 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["MySQL", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61222
note: "2026-12-30: merged by kamipo with his own commit 119fcd32ec on top: our guard also required an empty counter, but a dup or records added in memory carry a count and still raised. Lesson: ask whether the narrower condition is needed at all. 2026-12-30 (coordinator): reproduced on 8-1-stable, main and the fix with a separate script. Held for Thomas to approve opening. 2026-12-30: found by checking recent merges against 8-1-stable, not by an app. Two earlier heads were rejected in review: 727cef7935 skipped every new owner and could corrupt the count of an existing row, 810f6a7155 skipped every zero and could save a stale count for a polymorphic counter."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #60877","open PRs naming update_counter that change activerecord/lib/active_record/associations/has_many_association.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Ne0YQPIDgc5rsHhAekd, head: "727cef7935951c1e2f6633a36dfd40035ee0d2ec", date: 2026-12-30, verdict: changes, open: "deleting through Post.new(id: existing) committed and left the count too high; reproduced, head dropped"}
  - {reviewer: neon, orb: TU-035Ne0agmIxvG5ra7Ciaoa, head: "727cef7935951c1e2f6633a36dfd40035ee0d2ec", date: 2026-12-30, verdict: changes, open: "the same corruption, also with dependent: :destroy; reproduced, head dropped"}
  - {reviewer: neon, orb: TU-035Ne0agmIxvG5ra7Ciaoa, head: "810f6a7155ae0f71201047f6e771d23d5c9b179f", date: 2026-12-30, verdict: approve, open: "no blockers; the commit message overstated which removals raise, corrected in the next head"}
  - {reviewer: astra, orb: TU-035Ne0YQPIDgc5rsHhAekd, head: "810f6a7155ae0f71201047f6e771d23d5c9b179f", date: 2026-12-30, verdict: changes, open: "a stale polymorphic count could be saved with partial_inserts = false, and saved owners changed; reproduced, head dropped"}
  - {reviewer: astra, orb: TU-035Ne0YQPIDgc5rsHhAekd, head: "774bc87b3bfbcdb29d4490718f610555711975a6", date: 2026-12-30, verdict: approve, open: "no findings on code, tests or text; two wording corrections in the evidence README, applied; SQLite only, no full suite by the reviewer"}
  - {reviewer: neon, orb: TU-035Ne0agmIxvG5ra7Ciaoa, head: "774bc87b3bfbcdb29d4490718f610555711975a6", date: 2026-12-30, verdict: approve, open: "no findings; SQLite only, 2470 association, counter-cache and autosave tests, no full suite by the reviewer"}
  - {reviewer: thomas, head: "774bc87b3bfbcdb29d4490718f610555711975a6", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link and the recommendation; asked to open it"}
---

# Skip a zero counter update on a new owner with an empty counter

Since #60877, replacing a `has_many :through` collection also considers records built on the intermediate association when the associations have no scopes. If `Tagging` counts its post and `general` is saved, this raises "cannot update a new record":

```ruby
post = Post.new(title: "t", body: "b")
post.taggings.build(tag: general)
post.tags = [misc]
```

No tagging was deleted from the database, but `update_counter` calls `increment!` with zero. `clear` on a plain `has_many` can do the same.

Skip that call when the owner is new and its counter is empty. Keep the existing behavior when records were removed from the database or the owner already holds a count.

## For Thomas

What breaks: A post can store how many taggings it has. If code builds a tagging on an unsaved post and then replaces the whole tag list, Rails removes the built tagging and tries to lower the stored count by zero. The post isn't in the database yet, so Rails raises.

What changes: Rails skips that empty update for an unsaved post whose count is still zero. Saving the post counts the taggings that are left.

What still raises: an unsaved post whose count is already above zero, for example after `post.taggings << tagging` without an inverse. Skipping there could save a wrong count, so the error stays.

How likely people hit it: not very. On 8.1 the code ran but kept the replaced tagging, so it already did something odd.
