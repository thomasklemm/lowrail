---
id: PGV1
repo: ged/ruby-pg
fork: thomasklemm/ruby-pg
kind: perf
area: ext, PG::Result
reviewer: "larskanis"
branch: thomasklemm/result-values-all-strings-fast-path
head: "6888df5d2b09dc4b9357bd523e749a588f6cab93"
base: master
built_on: "af3422f653"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Adds an all-text fast path in PG::Result#values when using PG::TypeMapAllStrings (matching p_typemap->funcs.typecast_result_value == pg_tmas_result_value): checks PQfformat once per column instead of once per cell and inlines rb_str_new + PG_ENCODING_SET_NOCHECK instead of indirect typemap dispatch + pg_text_dec_string per cell. Ruby 4.0.10 YJIT (6/6 Callgrind JIT-flat, 30/30 wall JIT-flat): 1x5 3,193 -> 3,053 Ir (-4.4%, A/A 0.00%) / 0.40 -> 0.38 us (-6.2%); 20x10 86,880 -> 74,766 Ir (-13.9%, A/A 0.18%) / 13.13 -> 11.70 us (-10.6%); 100x15 644,818 -> 550,812 Ir (-14.6%, A/A 0.14%) / 90.47 -> 79.54 us (-11.9%)."
evidence: [bench/upstream/pgv1/2026-12-21/cg-wall-yjit]
rank:
risky: false
pr: 802
state: closed
note: "2026-12-21 closed: larskanis pointed out that Active Record configures PG::TypeMapByOid (@raw_connection.type_map_for_results), not PG::TypeMapAllStrings, so a TypeMapAllStrings-only fast path does not fire in Active Record and is not worth maintaining. Closed with a polite thank-you. ~35-line C diff across ext/pg_result.c, ext/pg_type_map_all_strings.c, ext/pg.h + edge-case specs in spec/pg/result_spec.rb (93/93 green)."
ownership: {date: 2026-12-21, checked: ["all 12 open PRs on ged/ruby-pg for pgresult_values, pg_result.c, pg_type_map_all_strings.c"], hits: []}
passes:
  - {reviewer: thermos, head: "5125b8e8149dce1d4adba21930b6a1079371db09", date: 2026-12-21, verdict: approve, open: "verified GC pinning, RB_GC_GUARD(self), VLA safety, encoding parity, binary fallback, Ractor safety, and pg_tmas_result_value pointer match across TypeMapAllStrings.new"}
  - {reviewer: thermos, head: "6888df5d2b09dc4b9357bd523e749a588f6cab93", date: 2026-12-21, verdict: approve, open: "final re-review of C changes + edge-case #values specs"}
  - {reviewer: thomas, head: "5125b8e8149dce1d4adba21930b6a1079371db09", date: 2026-12-21, verdict: approve, open: "approved implementing and opening PGV1 in chat 2026-12-21"}
---

# Add all-text fast path for `PG::TypeMapAllStrings` in `PG::Result#values`

When `PG::Result#values` uses `PG::TypeMapAllStrings` (the default result typemap, used by Active Record on every `SELECT`), the inner cell loop dispatches through `p_typemap->funcs.typecast_result_value` (`pg_tmas_result_value`), calls `PQfformat(pgresult, field)` on every cell despite column formats being invariant across rows, and makes a cross-TU call to `pg_text_dec_string`.

This adds an all-text fast path in `pgresult_values` when `p_typemap->funcs.typecast_result_value == pg_tmas_result_value` (covering both the default frozen singleton and `PG::TypeMapAllStrings.new`):
- Checks `PQfformat(pgresult, field) == 0` once per column, falling back to the generic loop if any column is binary.
- Inlines `PQgetisnull` / `rb_str_new` / `PG_ENCODING_SET_NOCHECK` and `rb_ary_push` across the row loop, eliminating R × C indirect calls, (R − 1) × C `PQfformat` PLT calls, and R × C cross-TU calls.

Instructions and time per call (Ruby 4.0.10, YJIT):

| Result size | Instructions (Callgrind) | Time (10 rounds) |
| --- | ---: | ---: |
| 1 × 5 | 3,193 → 3,053 Ir (−4.4%) | 0.40 → 0.38 µs (−6.2%) |
| 20 × 10 | 86,880 → 74,766 Ir (−13.9%) | 13.13 → 11.70 µs (−10.6%) |
| 100 × 15 | 644,818 → 550,812 Ir (−14.6%) | 90.47 → 79.54 µs (−11.9%) |
