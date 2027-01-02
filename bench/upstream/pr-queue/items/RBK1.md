---
id: RBK1
repo: rails/rails
kind: fix
area: "Active Record, transaction rollback"
reviewer: "paracycle (57638), kamipo (recent changes to the method)"
branch: rbk1-time-primary-key-rollback
head: "0bf469819787ca5d1dc8e6c8fdd0f5e58348f261"
base: main
built_on: "7b6b171f6fdbbd2d8f431b5f6cc4da76150fc9e0"
introduced_by: 57638
tracker: ["rails/rails#61249"]
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/rbk1]
impact: "Unreleased 8.2 regression since 2026-06-11: after a rollback, a record with a single timestamp primary key has the seconds as its id (5 for 03:04:05). A reload then looks for the wrong row, and the next save writes the wrong key on SQLite and raises on PostgreSQL. A model without its primary key attribute raises MissingAttributeError during the rollback; in active_type 2.8.0 this hides a separate NotImplementedError (DummyConnection#reconnect) that this fix does not solve."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "0bf469819787ca5d1dc8e6c8fdd0f5e58348f261", ran: ["bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11729 runs, no failures", "bundle exec rubocop on the changed files"], skipped: ["the mysql2, trilogy, postgresql and sqlite3_ractor suites", "the other Ruby versions of the CI matrix"]}
state: superseded
pr:
note: "2027-01-01: superseded by rails/rails 61249 (kamipo, merged 2027-01-01 as c5b8d7a773). It remembers each key column by its name instead of wrapping the id with Array(), so a time key and a missing id both survive a rollback. Our time key test fails on the parent of the merge (id 5) and passes on the merge and on main 789de24219, on SQLite and PostgreSQL. The probe on main gives the same output as our fix. Nothing to open. 2026-12-31: found by active_type 2.8.0 in the ecosystem round 3. Wait for kamipo's open 61249 before opening: it rewrites the same method and keeps Array() on the id (its head dd13567a87 still gives 5), so rebase onto it or suggest the fix there with Thomas's approval. 61249 already fixes the nil case, so drop that paragraph after rebasing. The nil case in the text has no test of its own."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #57638","open PRs naming restore_transaction_record_state that change activerecord/lib/active_record/transactions.rb","rails/rails#61249 and what references it"], hits: ["names restore_transaction_record_state, changes its file (2 open PRs name it): rails/rails#60029 (PR, open, paracycle): Add `ActiveRecord::Base#transaction_changes`","tracker: rails/rails#61249 (open): Keep what callbacks did around a savepoint rollback"]}
passes:
  - {reviewer: astra, orb: "TU-035ODxWbQAXcceTuY2zaW1", head: "bc88e41a44", date: 2026-12-31, verdict: changes, open: "a table without a primary key but with an id value raised on rollback; fixed on 0bf4698197"}
  - {reviewer: opus, orb: "TU-035ODxYQCmuvrp5Uq1chuV", head: "bc88e41a44", date: 2026-12-31, verdict: changes, open: "same finding; overlap with 61249; impact and text"}
  - {reviewer: astra, orb: "TU-035ODxWbQAXcceTuY2zaW1", head: "0bf469819787ca5d1dc8e6c8fdd0f5e58348f261", date: 2026-12-31, verdict: approve, open: "nil sentence reworded in the body only"}
  - {reviewer: opus, orb: "TU-035ODxYQCmuvrp5Uq1chuV", head: "0bf469819787ca5d1dc8e6c8fdd0f5e58348f261", date: 2026-12-31, verdict: approve, open: ""}
---

# Restore a time primary key after a rollback

On main, rolling back an update to a record with a timestamp primary key changes its id to the seconds:

```ruby
reading = Reading.create!(recorded_at: Time.utc(2026, 1, 2, 3, 4, 5))
Reading.transaction do
  reading.update!(value: 1)
  raise ActiveRecord::Rollback
end
reading.id # => 5
```

Since #57638, rollback compares and restores the id through `Array()`, which splits a `Time` into its parts. A later save then tries to write that id to the row, and a reload looks for it.

`Array(nil)` is empty, so rollback also rewrites a nil id unnecessarily. This raises `MissingAttributeError` when the model declares a primary key but lacks that attribute.

This compares and restores single and composite keys in their original shape, as in 8.1. Tables without a primary key are still skipped, even when they have an `id` column.

## For Thomas

What breaks: some tables identify a row by a point in time, such as when a measurement was taken. When a change to such a row is rolled back, the record in memory gets just the seconds as its identifier. Reloading it looks for the wrong row. Saving it again tries to overwrite the identifier in the database: SQLite accepts that, PostgreSQL raises an error.

What changes: Rails compares and restores the identifier as one value again instead of taking it apart.

Why it is safe: number, text and composite identifiers are restored as before, and tables without an identifier are still left alone.

Nothing left to do: kamipo rewrote the same method in #61249, merged on 2027-01-01, and that fixed it.
