---
id: TX1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Transaction
reviewer: "byroot / rafaelfranca"
branch: thomasklemm/tx-before-commit-skip-single-sort
head: "cd3e31ce9298b106029eb40ef058bcf041c6603d"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Skips DeadlockPreventionOrder sorting in Transaction#before_commit_records when a transaction has at most one unique record, handles records.size == 1 directly when before_committed_on_all_records is false, and passes a block to sort_by! instead of DeadlockPreventionOrder.to_proc (which allocated a Method and Proc per commit). On Ruby 4.1.0dev master ZJIT (7bc5bc38c7): before_commit_records (1 record) 1.72 -> 0.12 us (-93.0%, 30/30 JIT-flat, 10 -> 0 objs); single-record update! 161 -> 151 objs (-10 objs, wall within noise); 3-record transaction update! 334 -> 331 objs (-3 objs, wall within noise)."
evidence: [bench/upstream/tx1/2026-12-20/wall-yjit, bench/upstream/tx1/2026-12-20/wall-zjit]
rank:
risky: false
pr: 60795
state: closed
note: "2026-12-21: added 10-round Ruby 4.0.10 YJIT benchmark (30/30 JIT-flat: before_commit_records 1.73 -> 0.12 us -92.8% A/A -1.1%, single-record update! 176.03 -> 166.88 us -5.1% A/A -0.4%) and updated #60795 body to Rails PR template format. 2026-12-20: 8 lib lines in activerecord/lib/active_record/connection_adapters/abstract/transaction.rb. Tests: transactions_test.rb + transaction_callbacks_test.rb = 183 runs, 605 assertions, 0F/0E. Approved by independent adversarial review."
ownership: {date: 2026-12-20, checked: ["open PRs naming before_commit_records that change activerecord/lib/active_record/connection_adapters/abstract/transaction.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-20, verdict: approve, open: "verified both before_committed_on_all_records branches, empty/single/duplicate/in-callback-mutation parity; fixed commit message class name to Transaction"}
  - {reviewer: thomas, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-21, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-21"}
---

# Skip sorting single-record transactions in `before_commit_records`

### Motivation / Background

`Transaction#before_commit_records` calls `sort_by(&DeadlockPreventionOrder)` on every commit. Even when a transaction only contains a single record, this invokes `DeadlockPreventionOrder.to_proc` (`method(:new).to_proc`, allocating a `Method` and `Proc`), wraps the record in `DeadlockPreventionOrder.new`, and allocates sort buffers.

### Detail

- Skip sorting in `Transaction#before_commit_records` when there is at most one unique record.
- Handle the common `records.size == 1` case directly (`records.first.before_committed!`) when `ActiveRecord.before_committed_on_all_records` is `false`.
- Pass a block (`{ |record| DeadlockPreventionOrder.new(record) }`) to `sort_by!` when multiple records need sorting instead of `DeadlockPreventionOrder.to_proc`.

### Additional information

Time and allocated objects per call (Ruby 4.0.10, YJIT, 10 rounds):

| Benchmark | Before | After | Change | Objects |
| --- | ---: | ---: | ---: | ---: |
| `before_commit_records` (1 record) | 1.73 µs | 0.12 µs | −92.8% | 10 → 0 |
| single-record `update!` | 176.03 µs | 166.88 µs | −5.1% | 161 → 151 |
| 3-record transaction `update!` | 379.23 µs | 372.19 µs | within noise | 334 → 331 |

On Ruby 4.1.0dev (`7bc5bc38c7`, ZJIT), `before_commit_records` (1 record) drops from 1.72 µs to 0.12 µs with the same allocation savings.
