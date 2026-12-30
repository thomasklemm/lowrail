---
id: TGC1
repo: rails/rails
kind: fix
area: "Active Record, generated columns that were not selected, on PostgreSQL"
reviewer:
branch: touch-keeps-generated-columns-2
head: "532420cc3c4f673d39cbb200d3a063fff2e41ddc"
base: main
built_on: "f9c05d0874"
introduced_by: 48628
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/tgc1, bench/upstream/merge_hunt_2026_12_30/second-pass.tar.xz]
impact: "Unreleased 8.2 regression since 2026-05-14, PostgreSQL only: update or touch of a record loaded without a generated column adds that column to the record and lists it in saved_changes. The part about touch and locking is fixed on main by 61254. No app confirmed to hit it."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "532420cc3c4f673d39cbb200d3a063fff2e41ddc", ran: ["dirty_test.rb on PostgreSQL 15 on main 1e640f764a, Ruby 4.1.0: 74 runs, 0 failures; without the filter both new tests fail", "the probes in bench/upstream/tgc1: only the update of a partial record differs from main"], skipped: ["the full suites on this head; Buildkite runs them", "MySQL and MariaDB"]}
state: merged
pr: 61229
note: "2026-12-30, 19:49 UTC: kamipo merged his own 61254, which keeps the reload in touch and clears the change, the opposite of our touch part. He then rebased this PR, cut it to the filter in _update_row_with_constraints, and rewrote its title, message and description. We pushed nothing. Before that: Found by a random test of single-record writes against 8-1-stable. Tradeoff to accept: a column computed from updated_at stays old in the record after touch, as on 8.1; main refreshes it. An earlier head, 4765e21e87, kept the reload and counted those columns as touched, which was wrong after a rolled back deferred touch and for a deleted row."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #48628","open PRs naming _update_row, _update_row_with_constraints that change activerecord/lib/active_record/locking/optimistic.rb, activerecord/lib/active_record/persistence.rb"], hits: ["references #48628: rails/rails#48434 (PR, open, abaldwin88): Add `ActiveRecord.reload_attributes`","references #48628: rsim/oracle-enhanced#2941 (PR, open, yahonda): Refresh virtual columns on update with RETURNING ... INTO"]}
passes:
  - {reviewer: thomas, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link, the tradeoff and the recommendation; asked to open it"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "4765e21e87280419e6c0e9438f35e9fc44d1f1a7", date: 2026-12-30, verdict: changes, open: "a rolled back deferred touch left a value that was never committed, and a touch of a deleted row reported a saved change; reproduced, head dropped"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "071c15d6e197bdb5da743c19f263a22129df8bba", date: 2026-12-30, verdict: changes, open: "together with 4c8ccd95cf of GRO1 a touch after a rolled back update raised; reproduced, fixed in GRO1. The message overstated when it happens; corrected in the next head"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "no blockers; optional wording: a later update also refreshes a column computed from updated_at, not only a reload; body says so, commit message kept; probes on PostgreSQL in five trees, no full suite by the reviewer"}
  - {reviewer: neon, orb: TU-035Nj0kqKEusX4BKoqtXao, head: "d0e8ec596c8f736e9024d77266e903984dc3f87e", date: 2026-12-30, verdict: approve, open: "no blockers; both tests fail without the fix; found that touch raises NoMethodError on main for a record loaded without a float generated column, reproduced; optional: a test with a lock column, a default for the new argument, not taken; PostgreSQL and SQLite probes, no full suite by the reviewer"}
  - {reviewer: coordinator, head: "532420cc3c4f673d39cbb200d3a063fff2e41ddc", date: 2026-12-30, verdict: approve, open: "kamipo's version; tests with and without the filter and the probes run on PostgreSQL 15"}
---

# Don't load generated columns that were not selected on `update`

On PostgreSQL, updating or touching a record reloads its generated columns since #48628. That also added the ones left out of `select` to the record, and reported them as changed:

```ruby
# upper_title is GENERATED ALWAYS AS (upper(title)) STORED
document = Document.select(:id, :title).find(1)
document.update!(title: "Rails")
document.saved_changes.keys             # => ["title", "upper_title"]
document.has_attribute?(:upper_title)   # => true
```

Only ask the database for the generated columns the record has.

`touch` leaving generated columns changed was fixed in #61254.

## For Thomas

What breaks: PostgreSQL can compute a column from other columns. If a record is loaded without that column and then saved, main adds the column to the record and lists it as changed.

What changes: Rails only reads back the computed columns the record was loaded with. The wording and the reduced scope are kamipo's; he fixed the locking part himself.
