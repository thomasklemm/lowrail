# RBK1: the id after a rollback

**Superseded on 2027-01-01** by rails/rails 61249, merged as c5b8d7a773. It remembers each key column by its name instead of
wrapping the id with `Array()`. Ruby 4.1.0, SQLite and PostgreSQL 17.12:

| Rails | `transactions_test.rb` with the two tests of our branch |
| --- | --- |
| 75b4c54308, the parent of the merge | the time key test fails: expected 03:04:05, got 5 |
| c5b8d7a773, the merge | passes |
| main 789de24219 | passes |

[probe.rb](probe.rb) prints the same on main as with our fix ([run](runs/probe-main-789de24219.txt)). [savepoints.rb](savepoints.rb) adds
savepoints, a changed key, and writes in `after_rollback`: [before the merge](runs/savepoints-75b4c54308.txt) the id is 5 or the row isn't
found, [on main](runs/savepoints-main-789de24219.txt) all are right. active_type's suite was not run again. Rails has no test
of its own for a time key.

## The fix that was prepared

Rails main 903bb50d2a, 8-1-stable ee7a604794, fix 0bf4698197 (fork branch `rbk1-time-primary-key-rollback`), Ruby 4.1.0,
2026-12-31. Found by active_type 2.8.0 in the [third ecosystem round](../../../docs/upstream/ecosystem-round-3.md).

**Cause:** 5052ff19f7 (rails/rails 57638) wraps the remembered id with `Array()` in `restore_transaction_record_state`.
`Array(time)` is the time's ten parts and `Array(nil)` is empty, so both always differ from the current id.

**Fix:** compare with `Key#map_value` and write with `Key#where_hash`, which keep the shape of the key.
A model without a primary key is skipped, as on main. Without that guard, a record with a value in a plain `id` column
raises on rollback, as it does in 8.1. [probe.rb](probe.rb) does not cover this; the test for tables without a primary
key does.

[probe.rb](probe.rb) ([runs](runs)): new, updated and destroyed records with integer, explicit, nil, missing, composite, String
and time keys. The fix differs from 8-1-stable in one line, the order of the attribute names of a record loaded without
its id, which main has too.

**Siblings, also on 8-1-stable, so not part of this fix:** with a timestamp primary key, `find_each(batch_size: 1)` can repeat
the same row on SQLite and raises an invalid timestamp error on PostgreSQL. `find_each(start: time)` raises
`:start must contain one value per cursor column`, and `to_param` joins the parts of the time.
