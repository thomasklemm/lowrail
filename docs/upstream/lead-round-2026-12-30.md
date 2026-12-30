# Performance leads, re-ranked on 2026-12-30

A subagent went through every recorded performance lead against Rails main, Ruby 4.1 and the open pull requests. Five were
worth another look; the rest stay closed. Reasons marked "old" were read, not measured again.

## Worth another look

1. **SSQ1**, Solid Queue enqueue without a savepoint: built the same day and rejected by both reviewers. A rescued
   PostgreSQL lock timeout leaves the caller's transaction aborted, and callback reentry breaks on every database.
   Record: [SSQ1](../../bench/upstream/pr-queue/items/SSQ1.md).
2. **GC**, extra major GCs on Ruby 4.1: needs new measurements and overlaps ruby/ruby#17251. Only Thomas writes there.
3. **Strict `Accept` parsing** in Rails 8.2: waits for rails/rails#60387 and #60420, which change the same parser
   ([leads](rails-82-leads-2026-11-27.md)).
4. **Statement cache for `exists?`, `count` and `size`** on a plain association: count the calls in the apps first
   ([query building](query-building.md)).
5. **LGS1**, Logster backtraces for log lines it throws away: Discourse only, at most 1.26% of a request.

New ground, in two running threads: code patterns that ZJIT and YJIT compile badly, and Active Record encryption, 304
responses and production logging.

## Closed, reason new

| Lead | Reason |
|---|---|
| NK2 | covered by sparklemotion/nokogiri#3843 |
| ZL3 | ruby/ruby#20877 targets the same polymorphic sends |
| ACP1 | Ruby 4.1.0 has the ZJIT fix (ruby/ruby#18616); 0.44% of one job is left, interpreter only |
| PM1 | `QueryIntent` now sets 34 instance variables, so moving two out no longer gets it into the smaller slot |
| `index_with` | a plain `each` is slower in the interpreter for 3 to 8 keys; look again when Rails requires Ruby 4.1 |
| JSON escape | `tr!` is still fastest or close to it on 4.1 |
| PM2, T2, TO1 | rails/rails#57999 is closed, so nothing overlaps now, but the gains are too small or not exact |
| RF6 | no longer blocked, but at most 0.30% on average, and only with logging on |
| ZSV1 | merged as ruby/ruby#20169 |

## Closed, old reason still holds

- **Too small or only in rare paths:** IES1, MEC1, MK1, CB1, PI3, FH2, LBL1, DV1, PT1, LIAH1, CRSI1, C2, C3, ZSD1, PCC1.
- **Not exact or a loss elsewhere:** PM1b, TH1, HM3, HM4, EJD1, ELM1, ZGV1, SSQ2.
- **Gain only under YJIT, or none end to end:** TE1, YIB1, PGQ1.
- **Repository policy or no maintainer:** MATR1, PUMA1, UA1.

TWZ1 stays parked until Rails 8.2 leaves alpha.
