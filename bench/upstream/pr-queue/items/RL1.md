---
id: RL1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Result / RowLayout
reviewer: "byroot / rafaelfranca"
branch: thomasklemm/row-layout-fast-path
head: "b83220e6a6e3ebf72655da0c4a2de8762bc6728f"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Passes attributes_builder.names as expected_columns from Querying#_load_from_sql to ActiveRecord::Result#map_rows so exact and prefix column matches (the common SELECT \"table\".* case) skip RowLayout allocation, N column_map hash lookups, and per-row layout.build(row) calls; also skips layout.build(row) on fallback identity layouts (RowLayout#identity?). Guarded against nil gaps in sparse expected_columns (e.g. ignored_columns). On Ruby 4.0.10 YJIT & Ruby 4.1.0dev ZJIT (all windows JIT-flat): _load_from_sql (1 row, 13 cols) 22,764 -> 10,519 Ir (-53.8%, A/A 0.07%, 7 -> 5 objs) / 3.77 -> 1.69 us ZJIT (-55.0%); _load_from_sql (20 rows, 13 cols) 16.15 -> 14.29 us YJIT (-12.8%) / 13.45 -> 10.74 us ZJIT (-16.7%); limit(20).to_a (SQLite) -1.1% YJIT / -1.6% ZJIT."
evidence: [bench/upstream/rl1/2026-12-21/cg-yjit, bench/upstream/rl1/2026-12-21/wall-yjit, bench/upstream/rl1/2026-12-21/wall-zjit]
rank:
risky: false
pr: 60801
state: ready
note: "2026-12-21: ~25 lib lines across activerecord/lib/active_record/result.rb and querying.rb + comprehensive unit tests in result_test.rb. Tests: result_test.rb (27 runs, 91 assertions) + finder_test.rb + inheritance_test.rb + attributes_test.rb (442 runs, 1184 assertions), 0F/0E. First adversarial review (44b88ee5f6) caught sparse nil-gap edge case in builder.names (ignored_columns); fixed on b83220e6a6 and approved."
ownership: {date: 2026-12-21, checked: ["open PRs naming _load_from_sql, column_indexes, map_rows, initialize, identity?, matching_column_prefix? that change activerecord/lib/active_record/querying.rb, activerecord/lib/active_record/result.rb"], hits: ["names identity?, changes its file (12 open PRs name it): rails/rails#44236 (PR, open, khasinski): Warn on instantiating records w/ ambiguous columns"]}
passes:
  - {reviewer: thermos, head: "44b88ee5f62540175eaee6c9f061b5a886b9a096", date: 2026-12-21, verdict: changes, open: "nil gaps in sparse expected_columns (e.g. ignored_columns) could match nil == nil; fixed on b83220e6a6"}
  - {reviewer: thermos, head: "b83220e6a6e3ebf72655da0c4a2de8762bc6728f", date: 2026-12-21, verdict: approve, open: "verified dense Array#== fast path, sparse nil-gap guard, identity fallback, RBS annotations, and regression tests"}
  - {reviewer: thomas, head: "b83220e6a6e3ebf72655da0c4a2de8762bc6728f", date: 2026-12-21, verdict: approve, open: "approved implementing and opening RL1 in chat 2026-12-21"}
---

# Avoid `RowLayout` allocation and column hash lookups in `Result#map_rows`

### Motivation / Background

On every instantiating query, `ActiveRecord::Result#map_rows` allocates a `RowLayout`, looks up every column name in `column_map` via `each_with_index`, and calls `layout.build(row)` for every row — even in the common `SELECT "table".*` case where the result columns already match `attributes_builder.names` in slot order.

### Detail

- Pass `attributes_builder.names` as `expected_columns` from `Querying#_load_from_sql` to `Result#map_rows`.
- When `@columns` matches `expected_columns` (via `Array#==` for dense column maps, or a nil-safe prefix check for models with virtual/ignored columns), yield `(row, column_map)` directly without allocating a `RowLayout`.
- Add `RowLayout#identity?` so fallback layouts without shuffling (e.g. `SELECT table.*, <expr> AS alias`) also skip `layout.build(row)` per row.

### Additional information

Per-call cost on a 13-column model (Ruby 4.0.10 YJIT & Ruby 4.1.0dev ZJIT):

| Benchmark | Objects | Instructions (YJIT) | Time (YJIT) | Time (ZJIT) |
| --- | ---: | ---: | ---: | ---: |
| `_load_from_sql` (1 row, 13 cols) | 7 → 5 | 22,764 → 10,519 Ir (−53.8%) | 3.63 → 1.79 µs | 3.77 → 1.69 µs (−55.0%) |
| `_load_from_sql` (20 rows, 13 cols) | — | — | 16.15 → 14.29 µs (−12.8%) | 13.45 → 10.74 µs (−16.7%) |
| `limit(20).to_a` (SQLite) | — | — | 115.62 → 115.88 µs (−1.1%) | 105.33 → 102.56 µs (−1.6%) |
