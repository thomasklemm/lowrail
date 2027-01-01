# Rails 8.2 differential: associations against real databases (2026-12-26)

**With default settings, we found no unexplained change to association results in the cases compared** (SQLite,
PostgreSQL and MariaDB). The differences include intended fixes and one upgrade break: fixing reuse of preloaded
records exposes an existing exception when a through association orders by the through table. We also found a
pagination bug in the new opt-in `limits_per_record` feature. Rails fixed its plain `has_one` form on 2026-12-27;
the `has_one :through` form is **HOL1**, held for Thomas.

Main gained about 340 association commits since the 8.1 branch point, 172 merged PRs since 2026-12-22 alone, many in
preloading, joins, `has_one` ordering and `limits_per_record`. Our last differential
([rails-82-differential](rails-82-differential.md), 2026-11-04) compared generated SQL. This round runs the
associations against databases and compares records, order, query counts and exceptions. Below: pins and method,
the differences and their commits, HOL1, reach into apps, and what was not covered.

## Pins and method

* **Rails:** 8-1-stable `0a79505032` (v8.1.4.1-344), main `6bbb7b4a3a` (2026-12-27 04:32 +0900), merge base
  `8ae3d84277`. HOL1 is built on main `e74ea732ce` (2026-12-29), which still has the `has_one :through` form.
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

## HOL1: `has_one :through` with an offset under `limits_per_record`

With `limits_per_record` on (`limits_per_record_by_default`, `43e5d1685d` / #61031, or per association since
`c4da1759c9` / #61053), `eager_load` of `has_one :second_post, -> { order(:id).offset(1) }` joined a `LATERAL`
subquery or a numbered window with no `LIMIT 1`, so the join yielded several rows per owner:
`Author.order(:id).limit(2).offset(1).eager_load(:second_post)` returned authors 1 and 2 instead of 2 and 3
([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_offset_lpr.rb); five authors with three posts each).
**Rails fixed this plain `has_one` form on 2026-12-27** (`e2a7f9cd91`, merged in `2fbb0348f2`, reduced to
`reflection.reads_one_record?` by `135dab175e`). Our earlier fix (`abc82884b6`, Astra-approved) is superseded and
was never pushed. Main's fix leaves out `has_one :through`, since `reads_one_record?` is
`has_one? && !through_reflection?`, and that form is what HOL1 now covers.

* **Bug on main `e74ea732ce`:** `has_one :second_comment, -> { order(:id).offset(1) }, through: :first_post,
  source: :comments` under `eager_load`, `joins` or `left_joins` gives an owner a row for every comment past the
  first, so paginated owners come back wrong (author 1 twice in `pluck(:id)`: `[1, 1, 2, 3]`).
* **Fix:** `reader.reads_one_record?` → `reader.has_one?` at the subquery's `limit!(1)`
  ([patch](../../fixtures/corpus/rails-82-diff/patches/hol1-has-one-through-offset-limits-per-record.patch)).
  `reader` is the chain link, the through reflection itself at index 0, or the source where the source picks its
  records for each record in between. `reads_one_record?` is about reading by a key of its own and stays right for
  `picks_one_record?`, the preloader and the association scope; the comment above the line already says "A
  `has_one` reads one of the records its scope orders". Main dropped the `!scope.limit_value` guard on 2026-12-28, so
  an explicit `limit` no longer keeps the `LIMIT 1` away. Branch `thomasklemm/has-one-through-offset-limits-per-record`
  @ `987d2e2434` on `e74ea732ce`, pushed to thomasklemm/rails (rebuilt from `b4cb008fbc`, whose test and message it
  keeps). Negative offsets are left alone on purpose (Thomas): with `offset(-1)` on the through scope, `eager_load`
  returns records on main and nil for every owner on head on SQLite, as main's plain `has_one` already does. With
  `limit(0)` and an offset, `eager_load` now matches lazy loading on head while `preload` still returns nil. Astra
  approved `987d2e2434` with the negative-offset decision taken as given. Draft PR 5 in thomasklemm/rails, against
  the fork's main.
* **Test:** `test_eager_load_with_an_offset_through_a_record_in_between_reads_one_row_for_each_owner` gives author
  1's first post a third comment. It fails on base on SQLite, PostgreSQL and MariaDB (`[1, 1, 2, 3]` instead of
  `[1, 2, 3]`) and passes on head; a fix that adds `LIMIT 1` but drops the offset fails its record assertion. Scope
  tests on head: 92 / 162 / 95 runs. Association, relation and finder tests against base `e74ea732ce`: SQLite 3,554
  vs 3,553 runs and PostgreSQL 3,636 vs 3,635, all passing; MariaDB 3,561 vs 3,560 with six `find_or_create_by`
  concurrency failures or errors on each side.
* **Through shapes** ([probe](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_offset_probe.rb), 26
  shapes × 3 owner pages, `preload` and `eager_load` against lazy loading, owners with zero to four posts): on each
  database the change fixes `eager_load` with the offset on the through association (own order, desc order,
  unordered link, `limit(2)`, `limit(2).offset(1)`, nested through, a source that is itself a through) and makes
  nothing newly wrong apart from `offset(-1)` above. MariaDB's picks among unordered rows vary between runs on both
  trees. `belongs_to` sources, `has_one :through` sources, a `has_one` source with an offset, `source_type` with an
  offset and an explicit `limit(1).offset(1)` agree on base and head. `joins` and `left_joins` agree with lazy loading
  on every page on head and returned duplicate rows on main `90a920b270`.
* **Still wrong on base and head, not in this patch:**
  * **An offset on a `has_many` source** (`through: :first_post, source: :comments_after_first`) mispages owners
    under `eager_load`: there `reader` is the `has_many` source. `reader.has_one? || self.reflection.has_one?` fixes
    it too with nothing newly wrong in the probe and the scope tests green on SQLite and PostgreSQL; it is left for
    Thomas to decide, since it goes beyond the one line.
  * **An ordered `has_one :through` without an offset** was **HOL2**. Rails fixed the reported query on 2026-12-30
    (`9bf344551e`, rails/rails 61210), and HOL2 is `superseded`; see [below](#hol2-what-rails-fixed-and-what-is-left).
  * An offset on the through link returns wrong rows under `eager_load`; offsets on both links raise
    `NoMethodError` (`undefined method 'right' for nil`) on the window adapters.
  * `preload` differs from lazy loading for a nested through with an offset, a source that is itself a through,
    and a polymorphic `source_type` link whose first record is another type.
  * For the plain `has_one` on main: `eager_load` with `offset(-1)` finds no record on SQLite and MariaDB. An
    explicit `limit(2).offset(1)` now agrees with lazy loading on main `e74ea732ce`.
* **Upstream search (2026-12-29):** no open issue or PR covers it. chaadow's open PR 61138 changes how a
  `source_type` link picks its records, not this line, and merges cleanly with the head. Merged since 2026-12-27:
  #61095, #61101, #61082, #61091, #61103, #61106, #61109, #61112, #61127, #61128, #61129, #61130, #61137.
* Queue item [HOL1](../../bench/upstream/pr-queue/items/HOL1.md), `held` until Thomas has seen the draft in his fork.

With the option on, main matches lazy loading more often than with it off: 109–151 oracle failures per adapter
against 220–265 with it off, and none new except MariaDB picks among tied or unordered rows. That does not show
general parity.

## HOL2: what Rails fixed and what is left

Checked on main `789de24219` (2027-01-01) with SQLite, MariaDB 11.8, PostgreSQL 17 and MySQL 8.4.

* **The issue's script passes on main.** Rails now picks the record per owner in a subquery, as a `limit(1)` does.
  Alone, `eager_load` equals lazy loading for hash, Arel and SQL-string orders, ranked and `where` scopes, an offset on
  the association or its link, nested through and composite keys (15 generated data sets per database).
* **`distinct` on PostgreSQL and MySQL:** `eager_load` and `preload` are right. Lazy loading raises, with and without
  `limits_per_record`, because the reader adds the link's order to a `SELECT DISTINCT`. That is a separate reader bug.
* **Nested through a `has_one :through` that picks its own record:** all three strategies ignore that pick when the
  association is loaded alone. kamipo documents this in 61371. With the link named first, SQLite and MariaDB apply it.
* **`fallback_order` alone** doesn't match lazy loading on any of the four. After an order that leaves ties it can also
  differ on MariaDB and MySQL.
* **`preload`** still raises for an order on the link's table, and can differ from lazy loading when the association has
  a `where` of its own. `eager_load` is right in both.
* **A condition on the link's table raises on all four** when only the association is eager loaded. It ran before 61210.
* **Left on SQLite and MariaDB:** a picking `:through` association next to its link loads too many records
  (`eager_load(:posts, :top_comments)`) or raises (`eager_load(:top_comments, :posts)`)
  ([repro](../../fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_link_sibling.rb)).

Two attempts at that last case were dropped. [The first](../../fixtures/corpus/rails-82-diff/patches/hol2-row-number-links.patch)
(`a0519fd6ba`, never pushed) stopped sharing the link and named it apart inside the subquery. Its suites were green on
SQLite and PostgreSQL, but it predicted the subquery before the table had its alias, so `distinct` scopes and
schema-qualified self-joins that run on main raised, and scopes ran twice.
[The second](../../fixtures/corpus/rails-82-diff/patches/hol2-row-number-links-prepared-scope.patch), from Astra's
review, prepares the scope once on the real table: 52 added lines in four files. In 40 generated seeds on SQLite, 6 eager
loads that are right on main raise. Each includes an association whose source joins `posts` in SQL, and whose `eager_load` raises alone
on main. It can probably be patched further, but each round has found another collision between names inside and outside the
subquery. The [queue item](../../bench/upstream/pr-queue/items/HOL2.md) has a draft comment for the issue. The three attempts of
2026-12-29 are kept as patches next to these ([split per owner](../../fixtures/corpus/rails-82-diff/patches/hol2-has-one-through-order-limits-per-record.patch),
[correlated key](../../fixtures/corpus/rails-82-diff/patches/hol2-alternative-correlated-key.patch),
[`match_one_record`](../../fixtures/corpus/rails-82-diff/patches/hol2-simplified-match-one-record.patch)).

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
[`runs-2026-12-27-hol1-v3.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/13db77c023dbff5388969f52c11cb45d98bec1b4/bench/upstream/rails_82_assoc/runs-2026-12-27-hol1-v3.tar.xz)
(11 KB): the narrowed HOL1 head `b4cb008fbc` patch, the through probe on main, three candidates and head, the
plain probe, joins checks, and test and suite logs on head and base.
[`runs-2026-12-29-hol1-v4.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/d29144cfd9e34d8651f9f032b924f25a15bdcd99/bench/upstream/rails_82_assoc/runs-2026-12-29-hol1-v4.tar.xz)
(10 KB): the rebuilt HOL1 head `987d2e2434` patch, the 26-shape through probe on main `e74ea732ce` and head, the
unadopted source variant, and test and suite logs on head and base.
[`runs-2026-12-29-hol2.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/679a67200ac19b5ddad9b8c17a5344a818f90d74/bench/upstream/rails_82_assoc/runs-2026-12-29-hol2.tar.xz)
(10 KB): HOL2's rejected head `b495e4bec6` and Astra's alternative, with probes, edge cases and test and suite logs.
[`runs-2026-12-29-hol2-simplified.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/f79dcfa4f6cbcc4a3268fc8877e43be9e70d69e2/bench/upstream/rails_82_assoc/runs-2026-12-29-hol2-simplified.tar.xz)
(5 KB): the simplified HOL2 attempt, with probe and edge-case outputs against main.
[`runs-2027-01-01-hol2.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/7bb59f2764ce7e7f04c26d7bc1542832237caf72/bench/upstream/rails_82_assoc/runs-2027-01-01-hol2.tar.xz)
(253 KB): the probes and generated cases on main before and after the Rails fix and on both dropped attempts, the
reviewers' scripts and the suite summaries.
