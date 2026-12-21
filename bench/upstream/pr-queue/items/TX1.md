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
evidence: [bench/upstream/tx1/2026-12-20/wall-zjit]
rank:
risky: false
pr: 60795
state: ready
note: "2026-12-20: 8 lib lines in activerecord/lib/active_record/connection_adapters/abstract/transaction.rb. Tests: transactions_test.rb + transaction_callbacks_test.rb = 183 runs, 605 assertions, 0F/0E. Approved by independent adversarial review (commit message nit RealTransaction -> Transaction fixed on cd3e31ce92)."
ownership: {date: 2026-12-20, checked: ["open PRs naming before_commit_records that change activerecord/lib/active_record/connection_adapters/abstract/transaction.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-20, verdict: approve, open: "verified both before_committed_on_all_records branches, empty/single/duplicate/in-callback-mutation parity; fixed commit message class name to Transaction"}
  - {reviewer: thomas, head: "cd3e31ce9298b106029eb40ef058bcf041c6603d", date: 2026-12-21, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-21"}
---

# Skip sorting single-record transactions in `before_commit_records`

`Transaction#before_commit_records` calls `sort_by(&DeadlockPreventionOrder)` on every commit, which calls `DeadlockPreventionOrder.to_proc` (`method(:new).to_proc`, allocating a `Method` and `Proc`), wraps each record in `DeadlockPreventionOrder.new`, and allocates sort buffers even when the transaction only has a single record.

This skips sorting when there is at most one unique record, calls `records.first.before_committed!` directly in the common single-record case when `before_committed_on_all_records` is `false`, and passes a block to `sort_by!` when multiple records need sorting.

Allocated objects per call (Ruby 4.1.0dev `7bc5bc38c7`, ZJIT):

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `before_commit_records` (1 record) | 10 objs (1.72 µs) | 0 objs (0.12 µs) | −10 objs |
| single-record `update!` | 161 objs | 151 objs | −10 objs |
| 3-record transaction `update!` | 334 objs | 331 objs | −3 objs |
