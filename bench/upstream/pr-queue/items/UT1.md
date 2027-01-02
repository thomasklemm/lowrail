---
id: UT1
repo: rails/rails
kind: perf
area: "Active Record, update timestamps"
reviewer:
thread: T-01a2c696-4256-75b1-8c03-a7c36371c4e7
branch: thomasklemm/update-timestamps-single-scan
head: "9da0b4349ebe74029b3bdcd21359363889a09be2"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 47767
depends_on: []
stacked_on:
alternative_of:
evidence: [docs/upstream/uncovered-areas-2026-12-30.md, bench/upstream/ut1/UT1.patch, bench/upstream/ut1/diff.rb, bench/upstream/ut1/micro.rb, bench/upstream/uncovered_areas/uncovered-20261230.tar.xz, bench/upstream/ut1/comparisons-20270102.tar.xz]
impact: "Every Active Record update that checks for changes twice; it shows where an updated record has read JSON, serialized, encrypted or Action Text attributes. Instructions, YJIT / ZJIT: Sure bank import -3.8 to -6.0% / -3.9 to -5.8% (A/A up to 0.4%), Campfire PATCH message -1.6% / -1.9%, Fizzy PATCH comment -1.3% / -2.3% (ZJIT A/A 1.6%), Docuseal PUT template -1.4% (YJIT). CPU time: Sure import into a 180-row snapshot 3.0 and 3.8% (YJIT), 3.9 and 2.3% (ZJIT) in two runs; Campfire and Fizzy unresolved. No effect measured in Casa, Mastodon, Chatwoot, Lago, Redprints."
rank:
risky: false
state: held
pr:
note: "2026-12-30: rejected in review, do not propose. The first scan is observable: with a caller-supplied updated_at and a callback that switches the time zone, main stores 12:00 UTC and the change 16:00 UTC (bench/upstream/ut1/first_scan.rb, reproduced by the coordinator). The second scan alone cannot be dropped exactly either: comparing can raise or report errors. On main fc6a30bd24 the SQLite suite and the PostgreSQL 15 suite had 0 failures and 4 errors each. 2026-12-30: built and held, local only, nothing pushed. The second pass itself is deliberate (47767) and stays. 1,920-case differential identical in the interpreter, YJIT and ZJIT; SQLite suite 11,550 runs, 0 failures, 5 errors from this machine (no sqlite3 command, no pg gem). Missing before any proposal: independent review, PostgreSQL and MySQL suites. Accepted difference: an override of private should_record_timestamps? is called less often."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #47767","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/update-timestamp)","open PRs naming _update_record, create_or_update, record_update_timestamps that change activerecord/lib/active_record/callbacks.rb, activerecord/lib/active_record/timestamp.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nju6A58FESb1BCrLlDD, head: "6f105615ada828c2e7a61369c077623db134ee7b", date: 2026-12-30, verdict: changes, open: "stores another datetime when a callback switches the time zone; reproduced. Two timestamp columns with an overridden should_record_timestamps? save other columns"}
---

# Skip the second scan for changes in update timestamps

An update sets `updated_at` before the `before_update` callbacks and checks again after them, since #47767. Both times, Active Record first asks whether the record has changes. That compares the attributes read so far with their original values, and for JSON, serialized, encrypted and Action Text attributes it deserializes the original again.

Skip timestamp columns that are already changing before asking. After the callbacks, `updated_at` usually is, so the second scan is gone. If a callback restored the timestamp, or changed a record that had no changes before, the check still runs and `updated_at` is written.

Interpreter instructions to find a post, read one column and update its title:

| Column read | Before | After |
| --- | ---: | ---: |
| none | 1,698,051 | 1,654,356 |
| JSON with 20 keys | 1,916,168 | 1,827,357 |
| encrypted text | 2,193,075 | 2,046,707 |
