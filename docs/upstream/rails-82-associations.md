# Rails 8.2 differential: associations against real databases (2026-12-26)

**No accidental regression in Active Record associations between 8-1-stable and main.** With default settings,
main returns the same records in the same order as 8.1 in every case where the order is defined, on SQLite,
PostgreSQL and MariaDB. Each difference is a fix with a CHANGELOG entry; one fix makes a combination raise that
8.1 answered wrongly. The one accident is in the new opt-in `limits_per_record`: `eager_load` of a `has_one` whose
scope has only an `offset` returns wrong owners and records. That is **HOL1**, built and held for Thomas.

Main gained about 340 association commits since the 8.1 branch point, 172 merged PRs since 2026-12-22 alone, many in
preloading, joins, `has_one` ordering and `limits_per_record`. Our last differential
([rails-82-differential](rails-82-differential.md), 2026-11-04) compared generated SQL. This round runs the
associations against databases and compares records, order, query counts and exceptions. Below: pins and method,
the differences and their commits, HOL1, reach into apps, and what was not covered.

## Pins and method

* **Rails:** 8-1-stable `0a79505032` (v8.1.4.1-344), main `6bbb7b4a3a` (2026-12-27 04:32 +0900), merge base
  `8ae3d84277`. HOL1 is built on main `144524e705` (2026-12-27 06:30 +0900), which still has the bug.
* **Ruby 4.1.0** (`149c31e378`, `script/install-ruby`) on both sides; 8-1-stable runs on it. Both bundles pin
  sqlite3 2.10.2 (SQLite 3.54.1), pg 1.6.2, mysql2 0.5.7 and concurrent-ruby 1.3.8 and differ only in Rails and the gems it
  requires (main drops connection_pool, adds ractor-dispatch, psych, date, stringio).
* **Databases:** SQLite, PostgreSQL 17.12 and MariaDB 11.8.9 (the `mysql2` adapter; MariaDB has no `LATERAL`, so the
  MySQL 8 `LATERAL` path is untested). Library defaults, the configuration an app keeps when it upgrades
  (`association_scope_keeps_*` off, `limits_per_record_by_default` off). Main also runs once with
  `limits_per_record_by_default = true`.
* **Harness:** [fixtures/corpus/rails-82-diff/assoc/](../../fixtures/corpus/rails-82-diff/assoc/). 13 models seeded
  from one fixed seed (40 authors, 240 posts with STI, 600 comments with a default scope, polymorphic taggings with an
  ordered default scope, categorizations with a default `where`, three composite-key tables whose ids repeat across
  tenants). 91 association paths on 8 models (`has_one` with an order, an offset, ties and no order; `has_many :through`
  nested, with `source_type`, `distinct`, scopes on either table, through `has_one`; siblings sharing tables;
  composite keys; `inverse_of`) × 2–3 owner relations (all, a `limit`/`offset` page, a filtered set) × 7 strategies
  (lazy, `preload`, `includes`, `eager_load`, `includes` + `joins`, `preload` + `joins` + `distinct`, `includes` +
  `left_joins`). Each case prints the owners, every loaded record in order, whether its inverse points back at the
  owner object, the queries while loading and while reading, and the exception. Plus 400 reader calls (`count`,
  `size`, `first`, `last`, `pluck`, limits through chains), 50 joins, `where.associated`/`missing` and batch queries,
  20 writes and [127 targeted cases](../../fixtures/corpus/rails-82-diff/assoc/targeted.rb) for the newest commits
  (statement-cache decisions under `unscoped`, `scoping(all_queries:)` and per-request default scopes; through
  scopes that join their source; string foreign keys; `select` without keys; counter caches; join records built
  from through scopes; new owners; stale targets). 2,263 cases per side and adapter.
* **Comparison:** [cmp.rb](../../fixtures/corpus/rails-82-diff/assoc/cmp.rb) compares the raw outputs.
  [cmp2.rb](../../fixtures/corpus/rails-82-diff/assoc/cmp2.rb) sorts each list whose order the query doesn't define
  (rows of a join) and counts a difference only when neither side's A/A run differs on that case.
  [oracle.rb](../../fixtures/corpus/rails-82-diff/assoc/oracle.rb) checks each strategy against loading every
  owner's association on its own, within one run. PostgreSQL's A/A was identical after an `ANALYZE` before the cases;
  MariaDB's still varies wherever row order is undefined. Bisects: [bisect/checks.rb](../../fixtures/corpus/rails-82-diff/assoc/bisect/checks.rb); setup and runners: [env/](../../fixtures/corpus/rails-82-diff/assoc/env/README.md).

## Every difference is an intended fix

38 differences on SQLite and PostgreSQL, 39 on MariaDB (the extra one is a `has_one` without an order in the join,
whose picked row moves with predicate order). Query counts changed in 9 cases, all down.

| Difference (8.1 → main) | Cases | Commit | CHANGELOG |
| --- | ---: | --- | --- |
| `preload` of a scope that `select`s without the key returned every association empty; now returns the records (with the selected columns only) | 12 | `757b00ac6c` | yes |
| `eager_load` of a composite-key model with `limit`/`offset` returned extra owners (8 for `limit(4)`: two independent `IN` lists); now the right ones | 9 | `5998bcd70b` | yes |
| `preload(:tags, :ordered_tags)` where `ordered_tags` orders by the through table: 8.1 reused `tags`' records and returned the right records in the wrong order; main raises `StatementInvalid`, as `preload(:ordered_tags)` alone raises on both | 12 | `4858525502` | yes (the reuse fix) |
| `eager_load(:profile).find_each` stopped at the first batch with an author holding two profiles (27 of 40); now visits all 40 | 1 | `c766e47f2e` | yes |
| A new owner reads `has_many :through` records built in memory (`[]` before) | 4 | `7044c28909`, `66a63fcd98`, `0d693da280` | yes |
| Moving a record's `belongs_to` to another owner clears the old owner's `has_one` | 1 | `7396e208af`, `16299cfd9f` | yes |
| `has_many :through` delete of a record that wasn't associated no longer decrements the counter cache | 1 | `3c063bd2a9` | yes |
| `joins`/`left_joins`/`eager_load` of a through association whose through scope joins its source raised on PostgreSQL and MariaDB; now runs (same rows as SQLite on both versions) | 11 | `16280f9b04`, `aad180e157` | yes |
| Fewer queries: `Tag.preload(:taggings, :posts)` no longer loads the videos among the taggings (4 → 3); nested preloads under a through association reuse its records (5 → 3); a through scope with a hash condition on the through table joins instead of a second query (3 → 2) | 9 + 2 | `9ae08c3ee0`, `f591377a05`, `1de6e936c5` | yes |

**The one that can reach an upgrade:** an app preloading a through association ordered by a through-table column next
to a sibling that loads the same source records got the wrong order silently on 8.1 and gets `StatementInvalid` on
main. The same applies to the hash forms (`order(follows: { id: :desc })`, `reorder(...)`) Mastodon declares;
alone they raise on both versions
([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/through_table_order.rb)). The opposite case
improved: with a hash `where` on the through table, 8.1 returned the sibling's records unfiltered after a sibling
preload and main returns the right ones. No census app preloads one of these next to a sibling (searched 20 corpus
apps). Lobsters' `includes(:tags, taggings: :tag)` puts `:tags` first, which both versions load correctly; the reverse
order was wrong on 8.1 and is right on main
([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/lobsters_story_tags.rb)).

**Allocations fell 30.4%** over the 1,628 measured tree cases on SQLite (median −30.1%). The only increases are the
`select` cases above, where main builds records 8.1 dropped. Allocation counts, not time.

## Pre-existing, the same on 8.1 and main (recorded, no item)

* `eager_load` and `left_joins` of an association whose scope uses `joins` drop owners without a match: the scope's
  inner join sits inside the outer join chain. Same for a plain `has_many` with such a scope on every adapter and
  version; main only stops PostgreSQL and MariaDB raising for the through form.
* A `has_many :through` an ordered `has_one` (`through: :top_post`) loads the comments of all the owner's posts
  lazily and with `eager_load`, but only the top post's with `preload`. Main's `caf9ec83e8` (after the pin) changes
  this only with `limits_per_record`.
* `eager_load` drops duplicate through records that lazy loading keeps; `has_one` under `eager_load` takes an
  arbitrary row; `preload` of a scope ordered or filtered by the through table alone raises.

## HOL1: `has_one` with an offset under `limits_per_record`

With `limits_per_record` on (`limits_per_record_by_default`, `43e5d1685d` / #61031, or per association since
`c4da1759c9` / #61053), `eager_load` of `has_one :second_post, -> { order(:id).offset(1) }` joins a `LATERAL`
subquery or a numbered window with no `LIMIT 1`. The join yields several rows per owner, so
`Author.order(:id).limit(2).offset(1).eager_load(:second_post)` returns authors 1 and 2 instead of 2 and 3, and
author 1 gets its third post ([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_offset_lpr.rb), SQLite
and PostgreSQL). Without owner pagination each owner gets whichever row the join reads first. `preload` is right.
#61053's own example (`runner_up_post`) has this shape; its test passes because it loads every owner and the rows
happen to come back in order.

* **Fix:** the subquery adds `LIMIT 1` for a `has_one` whenever the scope has no `limit`, instead of only when it
  has neither limit nor offset (one condition,
  [patch](../../fixtures/corpus/rails-82-diff/patches/hol1-has-one-offset-limits-per-record.patch)). Local branch
  `thomasklemm/has-one-offset-limits-per-record` @ `e20e8e056c` on `144524e705`, not pushed.
* **Test:** `test_eager_load_with_an_offset_reads_one_row_for_each_owner` paginates the owners; it fails without
  the change on SQLite, PostgreSQL and MariaDB (`[1]` instead of `[1, 2]`). The association, relation and finder tests
  pass on all three with the change (3,468 / 3,542 / 3,471 runs); MariaDB's `create_or_find_by` concurrency failures
  also occur on base.
* **Differential probe:** the harness with `limits_per_record_by_default` on base and head changes only the
  `second_post` cases; every other case sends the same SQL. A
  [probe](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_offset_probe.rb) of `has_one` shapes around the
  condition (order only, `limit(1).offset(1)`, `limit(2).offset(1)`, `where` + offset, `has_one :through` with an
  offset, a `has_many` offset, a `belongs_to`) agrees with lazy loading on head for all of them; base also fails the
  `has_one :through` with an offset.
* **Upstream search:** no open issue or PR mentions `limits_per_record` (all 22 hits are the feature's own merged PRs).
* Queue item [HOL1](../../bench/upstream/pr-queue/items/HOL1.md), `held`.

With the option on, main otherwise agrees with lazy loading wherever the option claims to apply: 109–151 oracle
failures per adapter against 220–265 with it off, and none new except MariaDB picks among tied or unordered rows.

## Reach into apps

* **Lobsters** (927 examples, SQLite, Ruby 4.0.10 on both sides, since its frozen lock doesn't install on 4.1.0):
  0 failures on 8-1-stable (3 runs) and 0 on main, with rspec-rails pinned to `9fb6f4f0a3` (L1 in
  [app-suites](app-suites.md)) and activerecord-typedstore to `263050a196` (the #59141 break,
  [ar-gems-after-59141](ar-gems-after-59141.md)) in both copies.
* **Code search of 20 corpus apps** (the eight census apps, Lobsters, Discourse, Mastodon, Chatwoot, Loomio, Sure,
  Docuseal, Lago, rubygems.org, Fizzy, Campfire, Flow, Wikino) for the shapes that changed: no association scope with
  `select`, no composite-key association with eager loading, no eager-loaded `find_each` over a `has_one`, and no
  sibling preload of a through association ordered by its through table. The other census suites were not rerun.
* **Queries and allocations per request** in the census apps were not measured this round; census 15
  ([2026-12-22](rails-main-census-2026-12-22.md)) found allocations down in 70 of 71 operations.

## Not covered

MySQL 8 (its `LATERAL` path), Trilogy, `disable_joins`, `has_and_belongs_to_many`, association extensions,
`strict_loading` beyond two cases, and Active Record on non-main Ractors (new on main, no 8.1 baseline). Timing.

## Raw runs

[`bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/b48c6948d74f324ab9340662caa799287c07a9ea/bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz)
(4.7 MB, [data.tsv](../../data.tsv)): every case output, SQL and allocation file per tree, adapter and configuration,
the comparisons, probes and the Lobsters logs.
