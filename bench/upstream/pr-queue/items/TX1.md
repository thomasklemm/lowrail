---
id: TX1
repo: rails/rails
fork: thomasklemm/rails
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
kind: perf
area: Active Record, Transaction
reviewer: "byroot / rafaelfranca"
branch: skip-sorting-one-record-before-commit
head: "e67efbb30bd6e6841ea237c40ab9b0f5f877f1f1"
base: main
built_on: "a08502b3e0"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Rails default setting, Ruby 4.1.0, YJIT, SQLite in memory: before_commit_records with one record 2.04 to 1.47 us (A/A clean), 7 to 3 objects. A single update! saves 4 of 159 objects; its time changes by about 2% with an interval that reaches 0. With before_committed_on_all_records off it saves 9 objects."
evidence: [bench/upstream/tx1/2026-12-20, bench/upstream/tx1/2026-12-30]
rank:
risky: false
pr: 
state: held
note: "2026-12-30, measured: held by Thomas, because 0.6 us and 4 objects per commit do not show in a request that talks to a database server. Take it up again if commits with many small transactions turn up in a census. 2026-12-30: 60795 was closed only to free a slot for TRX1. Thomas wants good PRs back in the queue, so it waits here again. A new review found the closed form correct, but two object counts in its body were wrong (152 instead of 151, 338 to 335 instead of 334 to 331), it was measured with before_committed_on_all_records off although new apps have it on, and its branch for records.size == 1 did nothing for update!, which enrolls the record twice. This smaller form sorts in one place. Before opening: Astra and Opus on this head, a new body, and the OK of Thomas because it is a performance PR. Older notes are about cd3e31ce92. 2026-12-21: added 10-round Ruby 4.0.10 YJIT benchmark (30/30 JIT-flat: before_commit_records 1.73 -> 0.12 us -92.8% A/A -1.1%, single-record update! 176.03 -> 166.88 us -5.1% A/A -0.4%) and updated #60795 body to Rails PR template format. 2026-12-20: 8 lib lines in activerecord/lib/active_record/connection_adapters/abstract/transaction.rb. Tests: transactions_test.rb + transaction_callbacks_test.rb = 183 runs, 605 assertions, 0F/0E. Approved by independent adversarial review."
ownership: {date: 2026-12-20, checked: ["open PRs naming before_commit_records that change activerecord/lib/active_record/connection_adapters/abstract/transaction.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-20, verdict: approve, open: "verified both before_committed_on_all_records branches, empty/single/duplicate/in-callback-mutation parity; fixed commit message class name to Transaction"}
  - {reviewer: thomas, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-21, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-21"}
---

# Skip sorting a single record in `before_commit_records`

`Transaction#before_commit_records` sorts records to prevent deadlocks. Many transactions leave one record to sort, for example a single `update!`.

Skip the sort then. For more records, build the sort keys in a block instead of converting `DeadlockPreventionOrder` to a proc, which allocated a `Method` and a `Proc` each time.

With the default `before_committed_on_all_records = true`, on Ruby 4.1.0 with YJIT and SQLite in memory:

| One record | Before | After |
| --- | ---: | ---: |
| `before_commit_records` | 2.04 µs, 7 objects | 1.47 µs, 3 objects |
| `update!` | 159 objects | 155 objects |

## For Thomas

What changes: Rails sorts the changed records before every commit so that two transactions don't block each other. With one record there is nothing to sort, and Rails now skips that work.

What stays: which callbacks run, and in which order.

What it brings: about half a microsecond and 4 of about 160 objects for each commit of one record, measured with the Rails default setting. A whole `update!` in SQLite takes about 97 microseconds, so the gain there is below the noise of the measurement.
