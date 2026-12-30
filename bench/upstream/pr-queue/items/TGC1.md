---
id: TGC1
repo: rails/rails
kind: fix
area: "Active Record, touch with generated columns on PostgreSQL"
reviewer:
branch: touch-keeps-generated-columns-2
head: "d0e8ec596c8f736e9024d77266e903984dc3f87e"
base: main
built_on: "c79dafb115"
introduced_by: 48628
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/tgc1, bench/upstream/merge_hunt_2026_12_30/second-pass.tar.xz]
impact: "Unreleased 8.2 regression since 2026-05-14, PostgreSQL only: after touch, also through belongs_to touch: true, a stored generated column can count as changed. with_lock and lock! then raise, and the next save sends an extra UPDATE. A record loaded without the column is enough, and if the column is a float, touch itself raises NoMethodError. No app confirmed to hit it."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0, on the merge of GRO1 and TGC1 (157849aef5): 11029 runs, 0 failures", "all Active Record tests on PostgreSQL 17 on that merge: 12774 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the full suites on this head alone", "MySQL and MariaDB", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61229
note: "2026-12-30: Found by a random test of single-record writes against 8-1-stable. Tradeoff to accept: a column computed from updated_at stays old in the record after touch, as on 8.1; main refreshes it. An earlier head, 4765e21e87, kept the reload and counted those columns as touched, which was wrong after a rolled back deferred touch and for a deleted row."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #48628","open PRs naming _update_row, _update_row_with_constraints that change activerecord/lib/active_record/locking/optimistic.rb, activerecord/lib/active_record/persistence.rb"], hits: ["references #48628: rails/rails#48434 (PR, open, abaldwin88): Add `ActiveRecord.reload_attributes`","references #48628: rsim/oracle-enhanced#2941 (PR, open, yahonda): Refresh virtual columns on update with RETURNING ... INTO"]}
passes:
  - {reviewer: thomas, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link, the tradeoff and the recommendation; asked to open it"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "4765e21e87280419e6c0e9438f35e9fc44d1f1a7", date: 2026-12-30, verdict: changes, open: "a rolled back deferred touch left a value that was never committed, and a touch of a deleted row reported a saved change; reproduced, head dropped"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "071c15d6e197bdb5da743c19f263a22129df8bba", date: 2026-12-30, verdict: changes, open: "together with 4c8ccd95cf of GRO1 a touch after a rolled back update raised; reproduced, fixed in GRO1. The message overstated when it happens; corrected in the next head"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "no blockers; optional wording: a later update also refreshes a column computed from updated_at, not only a reload; body says so, commit message kept; probes on PostgreSQL in five trees, no full suite by the reviewer"}
  - {reviewer: neon, orb: TU-035Nj0kqKEusX4BKoqtXao, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "no blockers; both tests fail without the fix; found that touch raises NoMethodError on main for a record loaded without a float generated column, reproduced; optional: a test with a lock column, a default for the new argument, not taken; PostgreSQL and SQLite probes, no full suite by the reviewer"}
---

# Don't reload generated columns on `touch`

On PostgreSQL, `update` reloads generated columns since #48628, and so does `touch`. But `touch` leaves a column whose value differs marked as changed, so `lock!` and `with_lock` raise, and the next `save` sends an extra `UPDATE`. A record loaded without the column is enough:

```ruby
document = Document.select(:id, :title).find(1)
document.touch
document.with_lock { }
# RuntimeError: Locking a record with unpersisted changes is not supported.
```

If the column that was left out is a float, `touch` itself raises `NoMethodError`.

Leave generated columns alone in `touch`, as in 8.1. One computed from `updated_at` keeps its old value in memory after the touch, until the next update or reload.

Don't add a generated column that was not selected to the record on `update` either.

## For Thomas

What breaks: PostgreSQL can compute a column from other columns. On main, touching a record can make Rails think that such a column has an unsaved change. Locking the record then raises, and the next save writes to the database for no reason. If the column holds decimals (a float) and the record was loaded without it, the touch itself fails. Saving a child with `belongs_to touch: true` does the same to its parent.

Why: since May, Rails reads computed columns back after an update. Touching goes through the same code, but only marks the timestamps as saved.

What changes: Touching no longer reads computed columns back, as in 8.1. Updating still does, but only for columns the record was loaded with.

What to accept: if a column is computed from `updated_at`, the record in memory shows the old value after a touch. Main shows the new one. 8.1 shows the old one.

How likely people hit it: it takes a computed column plus a partial `select` or a value changed elsewhere, then a touch and a lock. I found no app that does this.
