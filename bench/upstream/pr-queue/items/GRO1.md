---
id: GRO1
repo: rails/rails
kind: fix
area: "Active Record, readonly generated columns on PostgreSQL"
reviewer:
branch: refresh-readonly-generated-columns-2
head: "cb57b0504f6fdbbeea7b12d8295f3c99ce1d17ff"
base: main
built_on: "c79dafb115"
introduced_by: 48628
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/gro1, bench/upstream/merge_hunt_2026_12_30/second-pass.tar.xz]
impact: "Unreleased 8.2 regression since 2026-05-14, PostgreSQL only: update, save and touch raise ReadonlyAttributeError for a record with an attr_readonly stored generated column when raise_on_assign_to_attr_readonly is on. dataCycle-CORE's Schedule model has that pattern; its code was read, the app was not run."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "cb57b0504f6fdbbeea7b12d8295f3c99ce1d17ff", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0, on the merge of GRO1 and TGC1 (157849aef5): 11029 runs, 0 failures", "all Active Record tests on PostgreSQL 17 on that merge: 12774 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the full suites on this head alone", "MySQL and MariaDB", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61228
note: "2026-12-30: Found by Astra while reviewing TGC1. Independent of TGC1: each applies alone, and the suites ran on the merge of both. An earlier head, 4c8ccd95cf, left touch raising after a rolled back update."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #48628","open PRs naming _touch_row, _update_row_with_constraints that change activerecord/lib/active_record/attribute_methods/dirty.rb, activerecord/lib/active_record/persistence.rb"], hits: ["references #48628: rails/rails#48434 (PR, open, abaldwin88): Add `ActiveRecord.reload_attributes`","references #48628: rsim/oracle-enhanced#2941 (PR, open, yahonda): Refresh virtual columns on update with RETURNING ... INTO","names _touch_row, changes its file (1 open PRs name it): rails/rails#60029 (PR, open, paracycle): Add `ActiveRecord::Base#transaction_changes`"]}
passes:
  - {reviewer: thomas, head: "cb57b0504f6fdbbeea7b12d8295f3c99ce1d17ff", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link, the tradeoff and the recommendation; asked to open it"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "4c8ccd95cf2c027913e72e277ea7d64a7f0a0feb", date: 2026-12-30, verdict: approve, open: "approved alone, but with TGC1 a touch after a rolled back update still raised; reproduced, fixed in the next head"}
  - {reviewer: astra, orb: TU-035NirjKxOBZQe9V027Oa8, head: "cb57b0504f6fdbbeea7b12d8295f3c99ce1d17ff", date: 2026-12-30, verdict: approve, open: "no blockers; a custom _write_attribute override no longer sees touch set changes aside and put them back, which is a private method; probes on PostgreSQL in five trees, no full suite by the reviewer"}
  - {reviewer: neon, orb: TU-035Nj0kqKEusX4BKoqtXao, head: "cb57b0504f6fdbbeea7b12d8295f3c99ce1d17ff", date: 2026-12-30, verdict: approve, open: "no blockers; both tests fail without the fix; touch no longer raises after an in-place change of an ordinary readonly attribute, reproduced and named in the body; PostgreSQL and SQLite probes, no full suite by the reviewer"}
---

# Fix updating a record with a readonly generated column

On PostgreSQL, updating or touching a record reloads its generated columns since #48628. That raises `ReadonlyAttributeError` for a column marked with `attr_readonly`, so the record can't be saved:

```ruby
class Schedule < ActiveRecord::Base
  attr_readonly :occurrences # GENERATED ALWAYS AS (...) STORED
end

schedule.update!(name: "Weekly")
# ActiveRecord::ReadonlyAttributeError: occurrences
```

It works on 8.1.

The check is for assignments, so skip it for the values the database returns, and for the changes that `touch` sets aside and puts back. Assigning the attribute still raises. `touch` also no longer raises when an ordinary readonly attribute was changed in place; that change is still not saved.

## For Thomas

What breaks: PostgreSQL can compute a column from other columns. Some apps mark such a column as readonly, because nobody should write to it. On main, every save or touch of an existing record in such a table raises an error, and nothing is saved.

Why: since May, Rails reads computed columns back after an update and puts them on the record. It did that through the method that refuses to write readonly attributes.

What changes: Rails puts the database's own values on the record without that check. Your code still can't assign the column. One side effect on every database: if code changed a readonly string in place, a touch used to raise and now works. The changed string is still never saved.

How likely people hit it: anyone on PostgreSQL with this pattern and the defaults of Rails 7.1 or later hits it on the first save. dataCycle-CORE has the pattern. I read its code and didn't run it.
