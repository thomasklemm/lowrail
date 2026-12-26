# Rails 8.2 differential: associations against real databases (2026-12-26)

**With default settings, we found no unexplained change to association results in the cases compared** (SQLite,
PostgreSQL and MariaDB). The differences include intended fixes and one upgrade break: fixing reuse of preloaded
records exposes an existing exception when a through association orders by the through table. We also found a
pagination bug in the new opt-in `limits_per_record` feature, recorded as **HOL1** and held for Thomas.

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
  composite keys; `inverse_of`) × 1–3 owner relations (all, a `limit`/`offset` page, a filtered set) × 7 strategies
  (lazy, `preload`, `includes`, `eager_load`, `includes` + `joins`, `preload` + `joins` + `distinct`, `includes` +
  `left_joins`). Each case prints the owners, every loaded record in order, whether its inverse points back at the
  owner object, the queries while loading and while reading, and the exception. Plus 400 reader calls (`count`,
  `size`, `first`, `last`, `pluck`, limits through chains), 50 joins, `where.associated`/`missing` and batch queries,
  20 writes and [127 targeted cases](../../fixtures/corpus/rails-82-diff/assoc/targeted.rb) for the newest commits
  (statement-cache decisions under `unscoped`, `scoping(all_queries:)` and per-request default scopes; through
  scopes that join their source; string foreign keys; `select` without keys; counter caches; join records built
  from through scopes; new owners; stale targets). 2,136 harness cases plus 127 targeted cases per side and adapter.
* **Comparison:** [cmp.rb](../../fixtures/corpus/rails-82-diff/assoc/cmp.rb) compares the raw outputs.
  [cmp2.rb](../../fixtures/corpus/rails-82-diff/assoc/cmp2.rb) sorts every list and owner sequence into a canonical
  form and counts a difference only when neither side's A/A run differs on that case; its separate order check
  covers lazy loading, `preload` and `includes`, not every defined order.
  [oracle.rb](../../fixtures/corpus/rails-82-diff/assoc/oracle.rb) checks each strategy against loading every
  owner's association on its own, within one run. PostgreSQL's A/A was identical after an `ANALYZE` before the cases;
  MariaDB's still varies wherever row order is undefined. Bisects: [bisect/checks.rb](../../fixtures/corpus/rails-82-diff/assoc/bisect/checks.rb); setup and runners: [env/](../../fixtures/corpus/rails-82-diff/assoc/env/README.md).

## Every difference is an intended fix

Of 2,136 harness cases per adapter, 38 had stable canonical result differences on SQLite and PostgreSQL and 39 on
MariaDB (the extra one is a `has_one` without an order in the join, whose picked row moves with predicate order).
Nine more had fewer queries with unchanged results. Among 127 additional targeted cases, eight had result
differences on SQLite and 19 on PostgreSQL and MariaDB, including 11 exceptions that main fixes. Two more targeted
cases had fewer queries with unchanged results. Cases below are harness + targeted.

| Difference (8.1 → main) | Cases | Commit | CHANGELOG |
| --- | ---: | --- | --- |
| `preload` of a scope that `select`s without the key returned every association empty; now returns the records (with the selected columns only) | 12 + 1 | `757b00ac6c` | yes |
| `eager_load` of a composite-key model with `limit`/`offset` returned extra owners (8 for `limit(4)`: two independent `IN` lists); now the right ones | 9 | `5998bcd70b` | yes |
| `preload(:tags, :ordered_tags)` where `ordered_tags` orders by the through table: 8.1 reused `tags`' records and returned the right records in the wrong order; main raises `StatementInvalid`, as `preload(:ordered_tags)` alone raises on both (78 of 240 posts had the wrong order on 8.1; the exception is exposed, not intended) | 12 | `4858525502` | yes (the reuse fix) |
| `eager_load(:profile).find_each` stopped at the first batch with an author holding two profiles (27 of 40); now visits all 40 | 1 | `c766e47f2e` | yes |
| A new owner reads `has_many :through` records built in memory (`[]` before) | 3 + 5 | `7044c28909`, `66a63fcd98`, `0d693da280` | yes |
| Moving a record's `belongs_to` to another owner clears the old owner's `has_one` | 1 + 1 | `7396e208af`, `16299cfd9f` | yes |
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

**Allocations fell 30.4%** in total across the 1,628 SQLite tree cases measured on both versions (median −30.1%).
They rose in the 12 `post_titles` cases, where main builds records 8.1 dropped, and in two `Author.page
:any_published` cases (526 → 534 and 549 → 555), reproducibly in the A/A runs. These are allocation counts, not
time.

## Pre-existing, the same on 8.1 and main in the cases compared (recorded, no item)

* `eager_load` and `left_joins` can drop owners when an association scope joins another table and filters on it. A
  plain `joins(:comments)` without the condition retained unmatched owners in our control on both versions and all
  three adapters. Main only stops PostgreSQL and MariaDB raising for the through form.
* A `has_many :through` an ordered `has_one` (`through: :top_post`) loads the comments of all the owner's posts
  lazily and with `eager_load`, but only the top post's with `preload`. Main's `caf9ec83e8` (after the pin) changes
  this only with `limits_per_record`.
* `eager_load` drops duplicate through records that lazy loading keeps; `has_one` under `eager_load` takes an
  arbitrary row. Preloading a scope ordered by the through table alone raises on both versions. A hash `where` on
  the through table can work alone.

## HOL1: `has_one` with an offset under `limits_per_record`

With `limits_per_record` on (`limits_per_record_by_default`, `43e5d1685d` / #61031, or per association since
`c4da1759c9` / #61053), `eager_load` of `has_one :second_post, -> { order(:id).offset(1) }` joins a `LATERAL`
subquery or a numbered window with no `LIMIT 1`. The join yields several rows per owner, so
`Author.order(:id).limit(2).offset(1).eager_load(:second_post)` returns authors 1 and 2 instead of 2 and 3, and
author 1 gets its third post ([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_offset_lpr.rb), SQLite
and PostgreSQL). Five authors have three posts each, numbered 10–12, 20–22 and so on. Without owner pagination each owner gets whichever row the join reads first. `preload` is right.
#61053's own example (`runner_up_post`) has this shape; its test passes because it loads every owner and the rows
happen to come back in order.

* **Fix:** the subquery adds `LIMIT 1` for a `has_one` whenever the scope has no `limit`, instead of only when it
  has neither limit nor offset. With the window function a negative offset is dropped first, since SQLite reads a
  negative `OFFSET` as zero and `row_number > -1 AND <= 0` would match nothing
  ([patch](../../fixtures/corpus/rails-82-diff/patches/hol1-has-one-offset-limits-per-record.patch)). `joins` and
  `left_joins` of the association change the same way: on base all three methods return `[[1, 12], [2, 21]]` for
  the paginated example, on the fix `[[2, 21], [3, 31]]`, as lazy loading does. Local branch
  `thomasklemm/has-one-offset-limits-per-record` @ `abc82884b6` on `144524e705`, not pushed.
* **Tests:** `test_eager_load_with_an_offset_reads_one_row_for_each_owner` paginates the owners; it fails without
  the change on SQLite, PostgreSQL and MariaDB (`[1]` instead of `[1, 2]`), and a fix that adds `LIMIT 1` but drops
  the offset fails its record assertion. `test_eager_load_treats_a_negative_offset_as_zero` (SQLite only) fails
  without the negative-offset line. The association scope tests pass on all three (57 / 118 / 56 runs). The
  association, relation and finder tests pass with the change on SQLite and PostgreSQL (3,469 / 3,542 runs) and on
  MariaDB (3,471 runs) apart from `find_or_create_by` concurrency failures: the saved run had seven failures or errors
  on head and six on base, where the new pagination test also failed; isolated base reruns varied down to five.
* **Differential probe:** on each adapter, the SQL changed in 18 `second_post` cases of the harness with
  `limits_per_record_by_default`. MariaDB also changed the order of values in 11 unrelated `IN` lists; after sorting
  those values, no other SQL differed. The saved
  [probe](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_offset_probe.rb) (order only, `offset(-1)`,
  `limit(1).offset(1)`, `limit(2).offset(1)`, `where` + offset, `has_one :through` with an offset, a `has_many`
  offset, a `belongs_to`) agrees with lazy loading on the fix for all 27 shape and page combinations on SQLite and
  PostgreSQL; base fails 2 and 1 of them. On MariaDB `offset(-1)` raises when loaded lazily but loads under
  `eager_load` on base and fix alike (the window function sends no `OFFSET`); every other combination agrees.
* **Still wrong on base and fix (separate, not in this patch):** an explicit `limit(2).offset(1)` mispages owners
  with enough records after the offset (three posts each: `[[1, 12], [2, 21]]` instead of `[[2, 21], [3, 31]]`; the
  probe's owners have too few posts to show it). `limit(0).offset(1)` returns `nil` under `eager_load` and `preload`,
  while lazy loading ignores the limit and returns the second post. An offset on both the intermediate `has_one`
  and the outer `has_one :through` raises `NoMethodError` (`undefined method 'right' for nil`) on the window adapters
  and misses targets on PostgreSQL.
* **Upstream search:** no open issue or PR mentioned `limits_per_record` in the search. Of 22 hits, 21 were merged
  PRs and #60605 was closed without merging.
* Queue item [HOL1](../../bench/upstream/pr-queue/items/HOL1.md), `held`.

With the option on, main matches lazy loading more often than with it off: 109–151 oracle failures per adapter
against 220–265 with it off, and none new except MariaDB picks among tied or unordered rows. That does not show
general parity.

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
[`runs-2026-12-26-hol1-v2.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/b0d8a62b37f77cfc2c1a362f8b09da74f0334937/bench/upstream/rails_82_assoc/runs-2026-12-26-hol1-v2.tar.xz)
(7.6 KB): the HOL1 head `abc82884b6` patch, its probe on base and head, and its test and suite logs.
