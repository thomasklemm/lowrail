---
id: RL1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Result / RowLayout
reviewer: "byroot / rafaelfranca"
branch: thomasklemm/row-layout-fast-path
head: "4913a9446145088164fbc3ae4aba8947839ff4fa"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: >-
  Skip RowLayout and per-column lookups for model loads in slot order. On the reviewed exact-match tree,
  _load_from_sql (13 columns, one row) drops from 7 to 5 objects and 46,636 to 30,412 interpreter instructions.
  Interpreter throughput rises from 169,750 to 238,054 calls/s for one row and 24,104 to 25,759 for twenty.
  A last-column alias adds a full comparison before fallback (97,602 to 94,130 calls/s).
evidence: [bench/upstream/rl1/recheck, bench/upstream/rl1/2026-12-21/cg-yjit, bench/upstream/rl1/2026-12-21/wall-yjit, bench/upstream/rl1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60801
state: merged
note: >-
  2026-12-21: Thomas approved the squash. Replaced b83220e6a6 with 4913a94461 using an exact lease, verified the
  PR head and revised body including ZJIT, and removed both review branches. Measured 79561d7786 and published
  4913a94461 have the same tree 8fc7d827cfa44802bbf74043e79fdae3e889015e.
  Only exact dense matches bypass RowLayout. Builder-side eql? avoids custom == losing aliases on b83220e6a6.
  Removed the manual prefix scan, identity branch and 50-line internal test. 2,377 differential cases identical to base
  in all three modes; SQLite 723 tests on each side, no failures or errors, same sequence skip.
  See bench/upstream/rl1/recheck/README.md for all controls. The original orb size is unverified; the old SQLite
  YJIT row mixed a +0.22% change in marginal medians with a -1.05% paired estimate. Do not reuse those timings.
  On a1.xxlarge, Ruby 4.0.10 interpreter 1/20 rows -29.5%/-5.4% thread CPU, SQLite unresolved, final alias +3.3%.
  YJIT 20 rows -11.4%, SQLite -3.0%, single row and alias failed A/A. Master 7bc5bc38c7 ZJIT -51.0%/-16.9%/-1.8%/+3.3%
  respectively. 30 rounds each, JIT-flat. ZJIT one row 366,313 to 701,313 calls/s (A/A 2.57%).
ownership: {date: 2026-12-21, checked: ["open PRs naming _load_from_sql, column_indexes, map_rows, initialize, identity?, matching_column_prefix? that change activerecord/lib/active_record/querying.rb, activerecord/lib/active_record/result.rb"], hits: ["names identity?, changes its file (12 open PRs name it): rails/rails#44236 (PR, open, khasinski): Warn on instantiating records w/ ambiguous columns"]}
passes:
  - {reviewer: thermos, head: "44b88ee5f62540175eaee6c9f061b5a886b9a096", date: 2026-12-21, verdict: changes, open: "nil gaps in sparse expected_columns (e.g. ignored_columns) could match nil == nil; fixed on b83220e6a6"}
  - {reviewer: thermos, head: "b83220e6a6e3ebf72655da0c4a2de8762bc6728f", date: 2026-12-21, verdict: approve, open: "verified dense Array#== fast path, sparse nil-gap guard, identity fallback, RBS annotations, and regression tests"}
  - {reviewer: thomas, head: "b83220e6a6e3ebf72655da0c4a2de8762bc6728f", date: 2026-12-21, verdict: approve, open: "approved implementing and opening RL1 in chat 2026-12-21"}
  - {reviewer: opus, orb: T-01a19978-214a-7547-8319-0117b72a0dc7, head: "79561d7786bf7b7583ce22eaf750c1fd6e7ccfb8", date: 2026-12-21, verdict: changes, open: "Code approved. Simplify wording, omit weak SQLite rate, keep late alias and add ZJIT evidence to record."}
  - {reviewer: opus, orb: T-01a19978-214a-7547-8319-0117b72a0dc7, head: "79561d7786bf7b7583ce22eaf750c1fd6e7ccfb8", date: 2026-12-21, verdict: approve, open: "Verified exact tree, controls, revised body and optional ZJIT sentence."}
  - {reviewer: opus, orb: T-01a19978-214a-7547-8319-0117b72a0dc7, head: "4913a9446145088164fbc3ae4aba8947839ff4fa", date: 2026-12-21, verdict: approve, open: "Verified identical tree, parent, single commit message, controls and revised body."}
  - {reviewer: thomas, head: "4913a9446145088164fbc3ae4aba8947839ff4fa", date: 2026-12-21, verdict: approve, open: "Approved squash and publication via coordinator."}
---

# Avoid `RowLayout` allocation and column hash lookups in `Result#map_rows`

For a typical `SELECT items.*`, the result columns already match the model's attribute names in slot order. `Result#map_rows` still builds a `RowLayout` and looks up each column just to return every row unchanged.

Skip that work when the result columns are exactly the model's attribute names, in order. Other queries still use `RowLayout`. A mismatch at the last column costs an extra comparison of the whole list.

On a 13-column model, loading one row allocates 5 objects instead of 7. Calls per second with benchmark-ips on Ruby 4.0.10 without a JIT:

| `_load_from_sql` | Before | After |
| --- | ---: | ---: |
| 1 row | 169,750 | 238,054 |
| 20 rows | 24,104 | 25,759 |
| 1 row, last column aliased | 97,602 | 94,130 |

With ZJIT on Ruby master, the one-row case goes from 366,313 to 701,313 calls per second.
