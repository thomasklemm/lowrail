# Rails main, merge by merge against 8.1 (2026-12-30)

**Three merges since 2026-11-15 broke something that works on 8.1 and that nobody had reported.** One deletes rows it
shouldn't, without an error. Two have small fixes, one merged and one open. The third is posted as an issue.

| | Merge | What breaks | State |
| --- | --- | --- | --- |
| **TSD1** | rails/rails 60825, 2026-12-25 | Removing a record through a `has_many :through` whose scope has an array condition on the join table also deletes its join rows outside that condition | Fix merged as rails/rails 61226, [record](../../bench/upstream/tsd1/README.md) |
| **HCC1** | rails/rails 60877, 2026-12-26 | Assigning a `has_many :through` of a new record raises after its join records were built, when the join model counter-caches the owner | Merged as rails/rails 61222, [record](../../bench/upstream/hcc1/README.md) |
| Array enums | rails/rails 54605, 2026-12-21 | With `load_defaults 8.2`, `Model.roles` in a class body loads the schema, so eager loading fails without a database | Posted as rails/rails 61208 |

A [second pass](#second-pass-connections-schema-and-writes) over connections, schema and writes found two older ones on PostgreSQL: **GRO1** and **TGC1**.
Their fixes are rails/rails 61228 and 61229, both merged. A [third pass](#third-pass-frameworks-outside-active-record) over the other frameworks,
back to the start of 8.2, found eleven more and one fault in a new option. A [fourth pass](#fourth-pass-the-merges-of-2026-12-30-and-31) over the 32 merges
after that found no regression that needs a fix. A [fifth pass](#fifth-pass-the-merges-up-to-2027-01-01) over the next 40 found one in the range and three older
ones. kamipo fixed three of the four after our report; the last is too rare for a PR. A [sixth pass](#sixth-pass-the-merges-up-to-789de24219) over the
next 26 found two breaks in the range and three older ones. Three are reported (2027-01-01). A [seventh pass](#seventh-pass-the-merges-up-to-35ddff2427)
over the next 28 found four in the range and two older ones, all in `through` associations. The first two are reported (2027-01-02).
An [eighth pass](#eighth-pass-the-merges-up-to-5c688a301d) over the next three found a new failure when saving a `has_one` owner with optimistic locking.

No app is confirmed to hit TSD1 or HCC1. GitLab's `User` declares associations of TSD1's shape.

## Method

rails/rails had 901 first-parent merges on main from 2026-11-15 to 2026-12-30. 630 of them change a `lib` directory for more than annotations.
I ranked them by risk (caching, loaded and dirty state, new records, generated methods, casts, time zones, changed return values),
read the riskiest diffs, and ran differential probes on Ruby 4.1.0 with SQLite unless noted.

Trees: 8-1-stable `90d8c33a0b`, main `acf5ef6405` (earlier probes `dbf47396ab` and `5a38d9417e`), the last merge before the window
`8217632cf8`, and the merge and its parent where a difference needed a cause.

TSD1 came from reading, not from a probe: the title spoke of new join records, but the changed helper had a second caller that deletes.
The random association tests had no scope with an array on the join table and a second join row outside it.

TSD1 took ten versions. Neon approves the last; Astra asks for changes in one rare case that 8.1 and main get wrong too, which Thomas
accepted. Both approve HCC1.
The merge list, probes, reviewer probes and full suite outputs are in
[probes.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/8d34b85e7c6c286c4a5309fa98c24398fa27aae0/bench/upstream/merge_hunt_2026_12_30/probes.tar.xz).

## Ranked areas

| Area | Merges | Probe | Verdict |
| --- | --- | --- | --- |
| Join records of `has_many :through` | 60825, 60877, 60997, 48647, 60767 | 384 + 120 + 81 cases; 43 kinds of condition × 7 deletions, also PostgreSQL; 2,000 random sequences | **TSD1, HCC1** |
| Enums | 54605, 60329, 60278, 59301 | declaration orders, eager loading without a table or database | **61208**; the rest are fixes |
| Rollback and record state | 63cbab383e, 60431, 57557, 60232, 60461, 61123, 59814 | 15,000 random sequences | Clean. Main restores the state that 8.1 left stale. Of 30 cases where only main missed the expected state, the largest groups are lucky passes on 8.1; I didn't explain the two single ones (`views`, `title`) |
| Attributes, dirty tracking, slots | 60777, 60687, 60905, 60685, 60645, 60878, 60757 | 6,000 + 1,500 seeds, ZJIT equals the interpreter | No regression in the window; see 58469 below |
| `has_one` and `belongs_to` autosave | 60768, 60921, 60236, 48640, 60815 | 2,500 seeds × 5 configurations; 288 cases with failing callbacks | Intended: a failed autosave now fails the save, where 8.1 returned `true` or `nil` |
| Deferred touches | 57557, 60431, 38146, 61149 | 1,000 seeds against immediate touches | Main is right far more often than 8.1. In a few seeds only 8.1 is; not explained |
| Relations, batches | 61197, 61195, 61189, 61154, 61156, 59777, 60898, 55833 | 40,000 queries each on SQLite and PostgreSQL; 6,000 batch cases | Fixes and intended changes |
| Association loading | all since 2026-12-27 | the [association harness](rails-82-associations.md) again, SQLite and PostgreSQL | No new difference |
| Association scopes | 59825, 59836, 60675, 61001 | 48 cases with `unscope`, `rewhere`, `or` | Handled upstream: the old result stays, with a deprecation warning |
| `destroy_async`, dependent destroy | 59793, 60133, 59938, 60332 | 414 cases; paranoia 3.1.0 and a hand-written soft delete | Clean |
| Cache stores and local cache | 60918, 60859, 60802, 60704, 60741 | 600 seeds per store; Redis and Memcached too | Clean |
| Time and durations | 60554, 60188, 60708, 59617, 60484 | 60,000 cases, `TZ=Europe/Berlin` | Fixes. TWG1 was known |
| Store accessors | 60956, 60865, 60769, 60716 | names, serializers, partial selects | See below |
| Active Job and Action Mailer | 60468, 60635, 59961, 60829, 59953 | mail and job arguments, matchers | See below |
| Action Pack | 60804, 60651, 60062, 60725, 60646, 60590 | 3,000 route sets, 2,699 lines of requests and headers | Fixes and intended changes |
| Action View | 60774, 60097, 59818, 60948, 59499, 59804, 59824, 60033 | 30,000 helper calls; inline templates with threads, fork and ZJIT | Intended |
| Callbacks, `class_attribute`, query cache | 60662, 59900, 60371, 60043 | 31 cases, also ZJIT | Clean |

## Changes that can surprise an app, not regressions

* **rspec-rails 8.1.2:** `have_enqueued_mail(...).with(user: 1)` fails since rails/rails 60468. rspec-rails 2957 fixes it on its main,
  unreleased. No issue for now, as [DECISIONS](../DECISIONS.md) says.
* **`store_accessor` with a name such as `valid`, `changed` or `frozen`** raises `DangerousAttributeError` since rails/rails 60769. The PR
  intends that for names like `save`; `valid` and `frozen` clash only through their `?` method. A scan of 664 files found no caller.
* **`has_one` and `belongs_to`:** a model whose `save` override returns `nil` after inserting now makes its owner's save fail (60815).
* **`wait: 1.month`** follows the calendar since 60635.
* **`f.label :active, value: false`** without a text shows "False", not the attribute's name. 9ee14c9c14 intends it.
* **`dup` of a new record** after `changes_applied` inserts the defaults, not the values (60878). No caller known.

## Outside the window

* **rails/rails 58469** (2026-08-13): `reset_column_information` on a model with live records removed `alias_attribute` methods, and
  overrides that call `super` raised `NoMethodError`. Fixed by rails/rails 61198 and 61271, both merged.
* A partial record read back from Marshal returns `nil` for a column that wasn't selected. 8.1 does the same with the 7.1 format, and main
  has only that one.

## Second pass: connections, schema, and writes

The coordinating thread asked for the groups the first pass left out. No merge there loses or corrupts data. **Reading generated columns back
after an `UPDATE` broke two things**, both on PostgreSQL only and since rails/rails 48628 (2026-05-14), before the window; rails/rails 59743
(2026-12-19) extended them to models with a lock column. Both fixes are on the fork, held.

| | What breaks | Who hits it |
| --- | --- | --- |
| **[GRO1](../../bench/upstream/gro1/README.md)** | Any `update` or `touch` of a record with an `attr_readonly` generated column raises | dataCycle-CORE's `Schedule`, from reading its code |
| **[TGC1](../../bench/upstream/tgc1/README.md)** | After `touch`, a generated column counts as changed: `with_lock` raises, `save` sends an extra `UPDATE`. For a record loaded without a float generated column, `touch` itself raises | No app confirmed; a record loaded without the column is enough |

Trees: 8-1-stable `90d8c33a0b`, main `645b605970` (schema fuzz, test transactions and both fixes: `c79dafb115`); Ruby 4.1.0, PostgreSQL 17, MariaDB 11.8 with trilogy, SQLite.

| Area | Merges | Probe | Verdict |
| --- | --- | --- | --- |
| Lost connections, interrupts, restored and aborted transactions | 60105, 60562, 60593, 60594, 60597, 60598, 60608, 60625, 60658, 60673, 60674, 60738, 60742 and others | 10,000 seeds on PostgreSQL, 5,000 on MariaDB, with connections killed and threads interrupted | No row lost without an error on main. `NoMethodError` escapes only on 8.1 |
| Pools, `load_async`, roles, forks | 60381, 60600, 60648, 60650, 60652, 60672, 60010, 60297 | 41 cases × 2 executors × 3 databases | One difference: main fixes a spurious `FutureResult::Canceled` |
| Lazy test transactions | 60684 | 22 cases × `lock_threads` × 3 databases, each in its own process | One narrow leak, below. Threads that share a connection with `lock_threads` off fail on both |
| Migrations of older versions on PostgreSQL | 59262, 60116, 60113, 58448, 57536, 60193 | 66 operations × 10 migration versions, with and without a table prefix | Same tables, except documented changes |
| Random migrations, reverts, dump and load | about 50 | 299 seeds per database | Fixes and intended changes. On MariaDB, `t.remove` of a foreign key column now works, and `indexes` is sorted by name |
| Bulk writes through relations | 60726, 60458, 60325, 60507 | 10,000 per database, every row compared | Only the announced errors for `with` and `distinct`, and an 8.1 bug with `where.not(n: [0, nil]).rewhere` that main fixes |
| Single-record writes | 56714, 60194, 60953, 59440, 59743, 60770, 60380, 56295, 60483, 60827, 59814, 61123 | 2,000 sequences per database, with and without partial inserts, state and stored rows compared | **GRO1, TGC1**; the rest are fixes |

[Probes, outputs, suites and the reviewers' scripts](https://github.com/thomasklemm/lowrail-data/blob/d00461ddc7536b10036472f4f969238c0421aabe/bench/upstream/merge_hunt_2026_12_30/second-pass.tar.xz).

**Already reported:** `add_index` and `t.index` with an array fail for column names with a space or a dash, so an app with such an index can't load
its `schema.rb`. The cause is rails/rails 55100 (2026-05-14), and the open rails/rails 60919 fixes it.

Not regressions, but they can surprise an app:

* **A raw connection kept from before the test** (`RAW = connection.raw_connection`) and used before any other query writes outside the test's
  transaction since rails/rails 60684, so the row stays. Asking for `raw_connection` inside the test works. Not reported.
* **SQLite `change_column` keeps the old default, null and limit** since e5b18066fe, as PostgreSQL and MariaDB do for the default and null. Changing
  `decimal(10,3)` to `:decimal` without options now raises `ArgumentError`.
* **`normalizes` on a generated column** also runs on the value an `UPDATE` returns (48628), so the record can differ from what `find` reads.
* **Explicit `nil`** for a nullable column with a default function is now stored as `NULL` (56714, 60194).

## Third pass: frameworks outside Active Record

The coordinating thread asked for the other frameworks, the merges known only by title, and mysql2, back to the 8.2 branch point (2025-10-14, 2,437
merges). **Twelve faults, each with a small fix.** Eleven are regressions from 8.1, GBD1 is a fault in a new option. TRX1 loses what a user typed.

| | Merge | What breaks | State |
| --- | --- | --- | --- |
| **[TRX1](../../bench/upstream/trx1/README.md)** | 51238 | With two rich text forms on a page, the second editor shows and changes the first form's content | Fix open as rails/rails 61251 |
| **[SLI1](../../bench/upstream/sli1/README.md)** | 58511 | Editing rich text raises when an attachment's partial has strict locals | Fix open as rails/rails 61253 |
| **[UFC1](../../bench/upstream/ufc1/README.md)** | 54468 | Active Storage rejects unlinked files, such as large request bodies from Puma | rails/rails 61241 |
| **[AJC1](../../bench/upstream/ajc1/README.md)** | 57140 | Test requests with `as: :json` and no params are sent as form data | rails/rails 61245 |
| **[RIN1](../../bench/upstream/rin1/README.md)** | 50623 | `render(component)` raises when `render_in` forwards its arguments, as with ViewComponent under New Relic | Reviewed |
| **[RLL1](../../bench/upstream/rll1/README.md)** | 50623 | `render(component, locals:)` in a controller loses the locals | rails/rails 61246 |
| **[RHM1](../../bench/upstream/rhm1/README.md)** | 59104 | Editing the String from `request.host` changes the request | Reviewed |
| **[RLC1](../../bench/upstream/rlc1/README.md)** | 57285 | Apps with the flipflop gem don't boot | rails/rails 61237 |
| **[TCB1](../../bench/upstream/tcb1/README.md)** | 56293 | `tag.p("a") { ... }` escapes the block's HTML | rails/rails 61238 |
| **[FRJ1](../../bench/upstream/frj1/README.md)** | 51781 | `from_json` skips a model's own `attributes=` | rails/rails 61239 |
| **[SEL1](../../bench/upstream/sel1/README.md)** | 56625 | Errors in streamed templates are no longer logged | rails/rails 61242 |
| **[GBD1](../../bench/upstream/gbd1/README.md)** | 57140 | `body:` on a GET test request goes into the URL | Queued |

Trees: 8-1-stable `7cde816f02`, main `8fee28d687`; Ruby 4.1.0. Each item records what ordinary code hits the fault and who was found.

| Area | How it was checked |
| --- | --- |
| Active Model, Active Support, Action View, Action Pack, Active Job, Mailer, Cable, Storage, Text, Mailbox | 8.1's own tests run against main's libraries; diffs of a few hundred merges read |
| Action Pack | Routes, request readers, bodies, conditional GET, streaming, `render` of objects, compared on both |
| Active Support, Active Model | Wide comparisons of core extensions, types, validations and JSON; messages, caches and Marshal data exchanged between versions |
| Active Storage | Attachables, callbacks, jobs, `becomes` |
| Action Text | About 30 rich text bodies through 28 readers and helpers; Trix in Chromium |
| Active Record on mysql2, MariaDB 11.8 | The write and record fuzzers of the earlier passes with prepared statements off and on, and main's full suite: no regression |

[Probes, outputs and the reviewers' scripts](https://github.com/thomasklemm/lowrail-data/blob/6b0b75498fe229b194ff47cfcfb2183c95f4b388/bench/upstream/merge_hunt_2026_12_30/third-pass.tar.xz).

**Already reported or known:** `MirrorService#mirror` reads the whole file into memory since rails/rails 57171; rails/rails 59746 is open for it.
The upload closed under a mounted app (60368) is known to the Rails team.

Intended or announced, but they can surprise an app or gem:

* **`stopping?` takes the job** (57472): Shoryuken 7.0.4 and Karafka 2.6.1 break until they accept it (SRY1, KFK1).
* **Inflections are frozen after boot** (57922), so adding rules at runtime or on reload raises.
* **`TransformJob` raises for a file that can't be transformed** (51951), where 8.1 discards the job. Rails checks before it enqueues the job.
  Apps that enqueue it themselves must check too; AlchemyCMS does.
* **`If-Modified-Since` must be an HTTP date** (57505). With other formats the answer is still 304, but the action's body runs.
* **`render content`** of an `ActionText::Content` adds the `trix-content` element (58511); 8.1 renders the partial only.
* **`middleware.args`** no longer holds keyword arguments (26b8833267); specs of Flipper and others read them.
* **Variant digests** no longer depend on whether `format:` is a Symbol (57731), so variants stored under the Symbol are made again. From the code, not run.

Also seen, not a regression: saving a new record after calling `record.becomes(Klass)` on it loses its attachments, on 8.1 too.

Reviews in this pass are by Astra and Opus only, because the Gemini allowance is used up.

## Fourth pass: the merges of 2026-12-30 and 31

The coordinating thread asked for the 32 merges from `8fee28d687` to `903bb50d2a`, most of them follow-ups in Active Record. **None breaks ordinary code
that worked on 8.1 or before the merge, so no fix was built.** One rare query got worse, and one intended change can lose a value an app writes.

**`ids` with `having` but no `group` (61264, fixed on main by 61302).** With `eager_load` and an order on the joined table, `ids` no longer grouped by the primary key:

```ruby
Author.eager_load(:posts).having("count(*) > 1").order("posts.score desc").ids
```

| | 8.1 and before 61264 | `903bb50d2a` |
| --- | --- | --- |
| SQLite | 10 ids | raises |
| MariaDB, without `ONLY_FULL_GROUP_BY` | 10 ids | 1 id, no error |
| PostgreSQL | raises | raises |

Loading the same relation gives SQLite's error and MariaDB's single record on 8.1 too. With `group(:id)`, or without the joined order, `ids` is right everywhere.

**Counter columns of a polymorphic `has_many` (61243, intended).** With `has_many :likes, as: :likeable, counter_cache: :likes_count`,
`post.update(likes_count: 5)` now returns `true` and doesn't save the count. The PR says so, and other counter caches already work that way. But the
column is also ignored when the `belongs_to` has no `counter_cache`, so an app that keeps the count itself loses its writes.
`update_columns`, `increment!` and `update_all` still work. A GitHub search found two apps with that mismatch, listopia and optimusbase;
neither writes the column.

Trees: 8-1-stable `ee7a604794`, before `8fee28d687`, main `903bb50d2a`; Ruby 4.1.0. All 32 library diffs were read.

| Merges | How they were checked | Result |
| --- | --- | --- |
| 61250, 61255, 61258, 61260, 61264, 61286, 61291 | 40,000 random relations on SQLite, 15,000 on PostgreSQL; every finisher with `eager_load` against the same relation without it, 5,976 cases | Fixes, except `ids` above |
| 61232, 61236, 61289 | 6,000 random `update_all`, `delete_all` and `touch_all` calls and 15 quoted orders on MariaDB, also with `ANSI_QUOTES` | Fixes |
| 61226, 61256 | 2,976 deletes through scoped `has_many :through` associations | Exact rows, or no worse than before |
| 61228, 61229, 61254 | 1,500 random write sequences and the GRO1 and TGC1 probes on PostgreSQL | Fixes |
| 61198, 61271, 61292 | 2,500 random sequences of declarations and resets; `attr_readonly` across subclasses; readers in threads during resets, also with ZJIT | Fixes; 8.1 raises in the threaded case |
| 61285 | Every order of three declarations around `encrypts` | Fix |
| 61243, 61248 | Counter columns in seven association forms | Intended |
| 61293, 60462 | 5,000 transaction sequences; 864 ways to add changed records to HABTM and `:through` | Same as before; 60462 restores 8.1 without `autosave` |
| 61296 | 351 combinations of `where` with `unscope`, `rewhere` and `merge` on aliases | Fix |
| 61280, 60988, 61220 | Passed bodies with locks, hijacking, files and exceptions; helper tests; `Enumerable#pick` | Clean |

61225, 61240 and 61259 are our own fixes, and 61277 and 61283 change tests only. 61263, also on the list, is still open.
Our open fixes merge cleanly with `903bb50d2a`, except HMT3: its test conflicts in `has_many_through_associations_test.rb`, its library change doesn't.

[Probes and outputs](https://github.com/thomasklemm/lowrail-data/blob/83ac57093449754414a3777ba4ea3649ba0ff20f/bench/upstream/merge_hunt_2026_12_30/fourth-pass.tar.xz).

## Fifth pass: the merges up to 2027-01-01

The coordinating thread asked for everything merged after `903bb50d2a`: 40 commits up to `61d50c4e85`, which was main except for one guide fix. **One of them
breaks something that works on 8.1. Checking `through` associations also found three older breaks that the earlier passes missed.** The released 8.1.4.1
gives the same right answers as 8-1-stable.

**The first three are fixed on main since 2027-01-01.** kamipo confirmed our [report](https://github.com/rails/rails/pull/61212#issuecomment-8280016850) as
regressions and merged rails/rails 61355 and 61356 the same day. On main `449e576edb`, `preload`, `includes` and `eager_load` give the same
records as 8.1.4.1 in all of these cases ([script](../../bench/upstream/merge_hunt_2026_12_30/through_61212.rb)). The fourth stays and gets no PR.

| Merge | What breaks | Databases |
| --- | --- | --- |
| rails/rails 61212, 2026-12-30 | `preload` and `includes` of a `has_many :through` raise, or load records its condition excludes | SQLite, PostgreSQL |
| rails/rails 61028, 2026-12-25 | `eager_load` of a `has_many :through` leaves records out | SQLite, PostgreSQL |
| rails/rails 61000, 2026-12-25 | `eager_load` raises if the scope in between reads a self-join by its alias | SQLite, PostgreSQL |
| rails/rails 61346, 2027-01-01, in the range | A limited `disable_joins` association with repeated records returns too few values | SQLite, PostgreSQL |

**`preload` with a condition written in SQL (61212).** This is the one an app is likely to hit. The scope in between joins an association, and the
source is another association on the same table:

```ruby
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :good_reviews, -> { where("stars > 3") }, class_name: "Review"
end
class Author < ActiveRecord::Base
  has_many :reviewed_books, -> { joins(:reviews).distinct }, class_name: "Book"
  has_many :good_reviews, through: :reviewed_books
end

Author.preload(:good_reviews).to_a # 8.1: the reviews with 4 and 5 stars. main: ambiguous column name: stars
```

With `where("reviews.stars > 3")` it doesn't raise and also loads the review with 1 star. The source is now joined under an alias, and the string reads the
other join. The PR says strings "are left as they are", and doesn't say that 8.1 handled them. The reader is right, and so is `where(stars: 4..)`.

**`eager_load` through nested joins (61028).** With `has_many :genre_books, -> { joins(reviews: :genre).where(genres: { n: 1 }) }` and the reviews through it,
`eager_load` now keeps only the reviews of that genre. The reader, `preload` and 8.1 return every review of those books.

**`eager_load` through a self-join (61000).** With `has_many :parent_books, -> { joins(:kids).where("kids_books.n > 0") }` and the kids through it, `eager_load`
raises "no such column: kids_books.n". 61338 fixed the reader, which raised on 8.1. `eager_load` worked there.

**A limit on a `disable_joins` association (61346).** If a record is repeated, `clubs.limit(3).pluck("clubs.id")` gives two values instead of three, and
`Club.from(clubs.limit(3), :clubs).count` gives 2. `pluck(:id)` is right. The limit picks rows `[1, 2, 2]`, and the query then asks for the ids 1 and 2.
Checked again after DJO2's merge (main e0ab9a5c59, [script](../../bench/upstream/limits_audit/repeated_record_limits.rb)): this stays, and so do grouped counts and `eager_load(…).limit(3)` with `update_all` or `delete_all`. Each needs a record that the association returns more than once. 8.1.4.1 is wrong or raises in most of these cases too; only `update_all` and `delete_all` with `eager_load` on an unordered association and the `from` count on an unordered one were right there. No PR: too rare, and the fix would undo how 61346 picks the limited records.

The open PRs 61306 and 61332 don't change the first three. The reproduced and reviewed comment for them is in [this text](../upstream-drafts/rails-through-preload-sql-string.md), posted with Thomas's OK on 2027-01-01 ([comment](https://github.com/rails/rails/pull/61212#issuecomment-8280016850)). Each came from a bisect over first-parent merges.

Intended or not worth reporting:

* `merge(select: { title: :t })` raises on main and works on 8-1-stable (61325). The PR says so, and it says 8.1.4.1 behaves as main does.
* In a block of `where.associated` on a self-referential association, `merge(Author.where(…))` reads the outer record, as `joins(:staff).merge(…)` always has.
  `where` and scopes called in the block are right since 61305. The block is new in 8.2.
* After `record.settings = {…}` on a `has_json` attribute, an accessor object read earlier no longer writes to the record (61307). `has_json` is new in 8.2.
* `preload` of a `through` association ignores its own condition if that and the scope in between join the same third table. 8.1 does too.
* `invert_where` on a `disable_joins` association drops or repeats records in rare chains.

Trees: 8-1-stable `ee7a604794`, before `903bb50d2a`, main `61d50c4e85`, and main with DJO2 `b7a1284d7c`; Ruby 4.1.0.

| Merges | How they were checked | Result |
| --- | --- | --- |
| 61346, 61290 | 8,001 random calls on SQLite and 5,001 on PostgreSQL, against the same association with joins | The limit above |
| 61314, 61323, 61338 | 1,755 `has_many :through` associations with scopes that join, against a walk in Ruby; reader, `preload` and `eager_load` | Readers right in 1,359, up from 1,200; none got worse in the range. Two through a `has_one` source are worse than on 8.1; not traced |
| 61262, 61263, 61311, 61339, 61341, 61343 | 7,002 random builds, reads and saves on SQLite, also without a detected inverse, and 901 on PostgreSQL | Fewer stale readers, no new ones |
| 61288, 61300, 61302, 61312, 61317, 61321, 61340, 61347 | 40,000 random relations on SQLite, 15,000 on PostgreSQL; 3,001 counts on each against the loaded records | Fixes; no right count became wrong |
| 61305, 61318 | 4,001 random nested blocks on SQLite, 2,501 on PostgreSQL | Fixes, except `merge` above |
| 61294 | 1,500 random sequences of declarations, resets and writes; the fourth pass's probes | Fixes |
| 61273, 61307, 61325, 61348 | Targeted cases | Fixes, except as listed |
| 61299, 61303, 61316 | A scan of every framework for public methods that became private | Only `pick`, which is known |

61310 and 61319 were only read. 61099, 61261, 61308, 61315, 61324, 61334, 61335, 61336 and 61337 change no library behavior.

[Probes and outputs](https://github.com/thomasklemm/lowrail-data/blob/f39c0bcfa36802d88c7da8565ee741c736e0de73/bench/upstream/merge_hunt_2026_12_30/fifth-pass.tar.xz).

## Sixth pass: the merges up to `789de24219`

The coordinating thread asked for everything after the fifth pass: 26 merges, `ed8856da68` to `789de24219`, which was still main when the pass ended.
**Two of them break something: 61361 stops some apps from booting, and 61355 makes `preload` load records that the source excludes. Checking how the
`through` merges work together also found three older breaks.** Nothing was built. The first three in the table were posted on 2027-01-01 with
Thomas's OK: 60755 and 61213 on rails/rails 61355 (issuecomment-8292121834), 61361 on its own PR (issuecomment-8292122186). The other two
are only recorded: the double condition is rare, and no gem or app with such a type is known.

**Update 2027-01-02:** rails/rails 61415 (merged 07:21 UTC) fixes both cases reported on 61355. Three related cases still fail on main `e19c77fb68`, and were
posted on 61415 with Thomas's OK (issuecomment-8302335864): `preload` omits records the reader returns, `preload` raises with a raw SQL join in
between (right in 8.1), and the reader raises with a subquery in the source's condition (right in 8.1). [Script](../../bench/upstream/merge_hunt_2026_12_30/through_gaps_61415.rb).

[One script](../../bench/upstream/merge_hunt_2026_12_30/sixth_pass.rb) shows all five on SQLite. The first, third and fourth give the same on PostgreSQL 17 and
MySQL 8.4.6; the other two don't depend on the database. The open rails/rails 61372 fixes none of them.

| Merge | What breaks | 8.1 |
| --- | --- | --- |
| rails/rails 60755, 2026-12-20 | Reading a `has_many :through` raises "ambiguous column name" | Returns records |
| rails/rails 61361, 2027-01-01, in the range | Loading a namespaced model with a counter cache raises `NameError`, also at boot with eager loading | Boots |
| rails/rails 61213, 2026-12-30 | `preload` loads records that the source's SQL condition excludes, if our own scope joins | Right |
| rails/rails 61355, 2027-01-01, in the range | `preload` loads records that the source's condition excludes, if our own scope has a condition on the same column | Right here, but wrong in other cases |
| rails/rails 59662, 2026-11-27, **our own PR**, and 61363, in the range | Attribute types that don't inherit from `ActiveModel::Type::Value` raise `NoMethodError` | Work |

**The reader (60755).** The likeliest of the five, because it needs no `preload`. The scope in between joins the source's table with a condition on it,
and the source has an SQL condition without a table name:

```ruby
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :good_reviews, -> { where("stars > 3") }, class_name: "Review"
end
class Author < ActiveRecord::Base
  has_many :live_books, -> { joins(:reviews).merge(Review.where(status: "live")) }, class_name: "Book"
  has_many :good_reviews, through: :live_books
end

author.good_reviews # 8.1: the good live reviews. main: ambiguous column name: stars
```

`joins(:reviews).where("reviews.stars > 3")` in between does the same. 8.1 dropped the join and put its condition on the source. 60755 keeps the join on
purpose, for scopes that join another table, and doesn't mention this case. 61355 fixed the same error in `preload`. Writing `reviews.stars` avoids it.

**Loading a namespaced counter cache (61361).** `belongs_to` now finds `Blog::Post` from `Blog::Comment`, and so loads it while `Blog::Comment` is still half loaded:

```ruby
class Blog::Comment < ApplicationRecord
  belongs_to :post, counter_cache: true
  KINDS = %w[a b]
end
class Blog::Post < ApplicationRecord
  validates :kind, inclusion: { in: Blog::Comment::KINDS }
end
```

Eager loading starts with `comment.rb` and raises "uninitialized constant Blog::Comment::KINDS". An enum, scope or class method defined after the `belongs_to` does
the same. Models without a namespace, and a `class_name:` with the full name, already raise on 8.1, so this adds namespaced models to a known limit. The PR
doesn't mention it. Defining the constant above the `belongs_to` avoids it.

**`preload` when our own scope joins (61213).** What is left of the fifth pass's first finding. 61355 covers it only if our own scope doesn't join:

```ruby
class Book < ActiveRecord::Base
  has_many :good_reviews, -> { where("reviews.stars > 3") }, class_name: "Review"
end
class Author < ActiveRecord::Base
  has_many :reviewed_books, -> { joins(:reviews).distinct }, class_name: "Book"
  has_many :good_reviews, -> { joins(:book).where(books: { published: true }) }, through: :reviewed_books
end

Author.preload(:good_reviews) # also loads the review with 1 star
```

The reader and `eager_load` are right.

**`preload` with two conditions on one column (61355).** With `live_reviews, -> { where(status: "live") }` as the source and `-> { where(status: %w[live draft]) }` on
the `through`, over the same `reviewed_books`, `preload` also loads the drafts. Our condition replaces the source's in a merge. It needs the scope in between
to join the source's table. 8.1 and main before 61355 don't load the drafts; 8.1 ignores our own condition in some of these cases instead.

**Attribute types (59662, 61363).** The documentation of `attribute` allows types that only "respond to the methods defined on the value type" and recommends
inheriting. Our 59662 asks every type for `freezable?`, and 61363 asks for `normalized?` in every `where`. A type with all of 8.1's methods raises
on the first read or write. I know of no gem or app with such a type.

Not breaks, or not worth reporting:

* **SQLite only:** `eager_load`, `left_joins` and `where.missing` of a `through` raise "ON clause references tables to its right" if the scope in between has an SQL
  condition on the joined source table, and the source has a scope of its own (61230, 2026-12-31). 8.1 raises on PostgreSQL and MySQL too.
* `preload(:latest_order, :latest_order_cat)` with a condition on the second can now load the record of an older order. So does the reader on both versions;
  8.1 was right only with both names in one `preload`.
* `preload` through `includes(:reviews).where(reviews: …)` leaves records out if the source's scope joins (61213). 8.1's reader gave that same short list.
* `where(…).and(association.unscope(:order))` raises for an ordered `disable_joins` association. Older than this range.
* A copy of a changed record made with `Marshal` loses its changes. 8.1 does the same with the 7.1 format.
* Assigning a namespaced counter and saving no longer writes it. 61361 says so.

| Merges | How they were checked | Result |
| --- | --- | --- |
| 61355, 61356, 61360, 61369, 61371, 61332 | 7,000 random `through` associations against a walk in Ruby: `has_one`, `source_type`, nested links, limits, scopes that join; 3,000 on SQLite, 2,000 each on PostgreSQL and MySQL | Readers right in 2,660 of 3,000 on SQLite; 1,843 on 8.1 and 2,603 before the range. The breaks above |
| 61358, 61301 | 2,501 random calls on each database, against the same association with joins; 80 merges and subqueries | Fixes. The stack overflows before the range are gone (DJO2) |
| 61357 | Seven scopes on seven kinds of relation | No difference from 8.1 |
| 61249 | 8,124 random transactions, 310 rollback and savepoint cases with callbacks | Fixes, nothing worse than before. 20 random cases are right on 8.1 and wrong since before the range; not traced |
| 61329, 61363 | 13 orders of `serialize`, JSON, `normalizes` and `encrypts`, inherited too | As on 8.1, or fixes |
| 61326 | Renders in threads, fibers, `with_locale` and mailers, with and without caches | No difference |
| 61361 | Load order with Zeitwerk, 16 eager loading cases | The break above |
| 61330, 61328, 61370 | Targeted cases, and the earlier `has_many` fuzzers | Fixes |

61239 is our own fix. 61322, 61327, 61351, 61352, 61354, 61188, 61190 and 61191 change no behavior.

[Probes and outputs](https://github.com/thomasklemm/lowrail-data/blob/24571a4bd6d40093978519867edf1fc8e60a30a7/bench/upstream/merge_hunt_2026_12_30/sixth-pass.tar.xz).

## Seventh pass: the merges up to `35ddff2427`

The coordinating thread asked for the 28 merges from `789de24219` to `35ddff2427`, and how they work together. **Two of them break something, both in
`through` associations: 61415 three times and 61383 once. Two older breaks turned up as well, and one of those is the likeliest to hit an app.** Nothing was
built. The first two were posted on 61415 on 2027-01-02 with Thomas's OK (issuecomment-8303073089). The cases posted there before are left out.

[One script](../../bench/upstream/merge_hunt_2026_12_30/seventh_pass.rb) shows all six. `DB_URL` runs it on another database: PostgreSQL 17 and MySQL 8.4.6 gave
the same, except where the table says so. The script gives the same on main `d653171433`, one merge later.

| | Merge | What breaks | 8.1 | Small exact fix? |
| --- | --- | --- | --- | --- |
| 1 | rails/rails 60755, 2026-12-20, older | Reading a `has_many :through` raises if the scope in between joins the source's table and filters it, both in SQL | Right | Not seen: the table's name is only in the SQL |
| 2 | rails/rails 61415, in the range | Ordering a `has_many :through` by an SQL string returns more records, if the scope in between uses `includes` or `eager_load` | Right | Likely |
| 3 | rails/rails 61415, in the range | `preload` ignores our own SQL condition, if the source's table isn't named like the association | `preload` right, the reader raises | Maybe |
| 4 | rails/rails 61415, in the range | `preload` ignores the source's condition if ours is on the same column, now also through `includes` | Source's condition right, ours ignored | Not seen |
| 5 | rails/rails 61383, in the range | `joins` raises "ambiguous column name" if the scope in between joins the source and another association that has an SQL condition | Raises too | Not tried |
| 6 | rails/rails 61109, 2026-12-28, older | `preload` through a `has_one` with `limits_per_record` raises if its scope uses `includes` and a condition | Right, without that option | Not tried |

No open PR fixes any of them. 60828, 60830 and 61345 change nothing in the script. 61306 and 61313 conflict with main, so I couldn't try them on it.
I searched rails/rails for existing reports and found none.

**1. A join and a condition written in SQL (60755).** Old apps have such scopes, it needs no `preload`, and it fails on all three databases:

```ruby
class Author < ActiveRecord::Base
  has_many :live_books, -> { joins("INNER JOIN reviews ON reviews.book_id = books.id").where("reviews.status = 'live'") }, class_name: "Book"
  has_many :reviews, through: :live_books
end

author.reviews # 8.1: the live reviews. main: table name "reviews" specified more than once
```

8.1 dropped the join, so the condition applied to the reviews themselves. 60755 keeps the joins of a scope that has an SQL condition, on purpose, and doesn't
mention this case. 61415 handles it only for joins by association name. `preload` returns all reviews of those books on both versions, and `eager_load` and
`joins` raise on both.

**2. An order that adds records (61415).** The two associations differ only by the order:

```ruby
has_many :live_books, -> { includes(:reviews).where(reviews: { status: "live" }) }, class_name: "Book"
has_many :reviews, through: :live_books                                                    # the live reviews
has_many :ranked_reviews, -> { order("stars") }, through: :live_books, source: :reviews    # main: drafts too
```

61415 moves the condition into a subquery when SQL names a column alone, and counts orders. The reader is fine with `order(:stars)`. In a trial, not counting the order if the
scope loads the source itself gave 8.1's records again, and the 872 tests of five association files passed. `preload` has returned the drafts since
rails/rails 59473 (2026-10-31), and `has_many :reviews, -> { order("stars") }` on the book does the same in the reader since 61152 (2026-12-29).

**3. An ignored condition in `preload` (61415).** It needs a table that isn't named like the association, as with `Blog::Comment`:

```ruby
# Book has_many :comments, in the table blog_comments
has_many :commented_books, -> { joins(:comments).where(comments: { status: "live" }) }, class_name: "Book"
has_many :good_comments, -> { where("stars > 3") }, through: :commented_books, source: :comments

Author.preload(:good_comments) # main loads every comment of those books
```

`stars` doesn't name its table, so main takes it for a condition on the books. A one-line trial fixed it, with the same tests passing, but made the posted
`bad_reviews` case raise, where it returns nothing now. So it isn't exact yet. On 8.1 only `preload` works here, which makes it rarer.

**4. Two conditions on one column (61415).** The sixth pass's finding about 61355, now also if the scope in between uses `includes` or `eager_load`. Ours replaces the
source's in a merge.

**5. Two joins of one table (61383).** With `joins(:good_reviews, :reviews)` in between and `where("stars > 3")` in `good_reviews`, naming the source first leaves
`stars` ambiguous. `Author.joins(…)` raises on every database, and `eager_load` on PostgreSQL and MySQL. Both worked on main before. 8.1 raises, so only apps on main can notice.

**6. `limits_per_record` (61109).** The option is new and off in every `load_defaults`. The subquery that picks the record leaves out the table that `includes` joins:
"no such column: reviews.status". Since this range (61372) it also raises if the `through` has conditions on the records in between.

Not breaks, or not worth reporting:

* **Saving an owner can now fail because of a record it no longer lists** (61367). With `autosave: true`, a changed record that a load leaves out is now saved, so
  `save!` raises if it's invalid, and it's deleted if marked for destruction. 8.1 lost the change without an error. The PR means this.
* **Needless saves are gone** (59870): a serialized value that is only encoded differently no longer counts as a change. Code that relied on a read and a save to
  rewrite old rows in a new format no longer does.
* **Model methods that Rails now calls.** 61395 and 61412 fixed four names. 45 of the other 150 names added since 8.1 still break a model or controller that defines
  them, such as `resolve_alias`, `read_attr`, `schema_context` and `association_cache`. None of that changed in this range. I know of no app that defines one.
* **SQLite only:** `joins` raises if the scope in between joins in SQL and the `through` ends at its own table. On 8.1 that join read the wrong table.

| Merges | How they were checked | Result |
| --- | --- | --- |
| 61372, 61383, 61389, 61398, 61399, 61403, 61413, 61415 | The sixth pass's 8,000 random `through` associations again, and 11,000 new ones with SQL, Arel, `references` and two joins of one table, on SQLite, PostgreSQL and MySQL. 6,000 more with `limits_per_record` | Of 4,889 new ones on SQLite the reader is right in 3,800; in 3,196 before the range, and 2,272 on 8.1. The breaks above |
| 61400, 61367, 61413 | 4,912 cases of counter caches, autosave and remembered empty `has_one :through`, on all three databases | Fixes, and the change in saving above |
| 59870, 61380, 61391 | 5,160 cases on SQLite: nine coders, before and after `encrypts`, rows encoded in twelve ways | 66 lost changes since 8.1 are fixed. Nothing got worse |
| 61374, 61381, 61384, 61385, 61393, 61399, 61406 | About 1,000 targeted cases: `pick`, subqueries, copies of `load_async`, deletes, models with their own `send`, errors with a job; on all three databases, locales apart | Fixes |
| 61388 | 20 runs with killed, exiting, failing and forking workers | Same results, about 0.1 s faster |
| 61395, 61412 | 150 method names added since 8.1, each defined in a model or controller | See above |

61376, 61379, 61390, 61396 and 61397 change tests, documentation or a gem version, and were seen by title only. 61401 changes the app generator and was only read.

[Probes and outputs](https://github.com/thomasklemm/lowrail-data/blob/cc271a21303f48bce3fc79bddc6c9c46b8314ccf/bench/upstream/merge_hunt_2026_12_30/seventh-pass.tar.xz).

## Eighth pass: the merges up to `5c688a301d`

**Removing a `has_one` record can make the next save of its owner fail.** The counter update now increments `lock_version`
in the database. The owner in memory keeps its old version if Rails cannot find the inverse association or the child forgot it on `reload`. No other writer is needed.
The change starts at [61405](https://github.com/rails/rails/pull/61405) for `dependent: :delete` and one round earlier at
[61400](https://github.com/rails/rails/pull/61400) for `:destroy`. The seventh pass missed the latter.

```ruby
class User < ActiveRecord::Base
  has_one :profile, foreign_key: :user_id, dependent: :delete
end
class Profile < ActiveRecord::Base
  belongs_to :account, class_name: "User", foreign_key: :user_id, counter_cache: :profiles_count
end

user = User.find(1)
user.profile = nil
user.update!(name: "New") # ActiveRecord::StaleObjectError
```

**[HLO1](../../bench/upstream/pr-queue/items/HLO1.md).** With `lock_version` and `profiles_count` on `users` and an existing profile,
8.1.4.1 saves but leaves the count one too high. A scope on `has_one` can also prevent inverse detection. `preload` and `eager_load` do not help.
Even with an automatic or explicit inverse, `user.profile.reload` before removal reproduces the error. After a reload, building,
creating or assigning a replacement also makes the next save fail. Without an inverse, creating a replacement already fails on 8.1.4.1.

The [follow-up probes and trial patches](https://github.com/thomasklemm/lowrail-data/blob/337bd80125d0cc82688bf79cbd5293bb30436322/bench/upstream/merge_hunt_2026_12_30/lock-version-has-one-20270102.tar.xz)
cover removals, replacements, direct deletes, `has_many` and rollbacks. Each column counts cases, not requests in apps.

| SQLite, Ruby 4.1.0 | Stale errors without another writer (3,150 cases) | Missed conflicts (4,410 cases) |
| --- | ---: | ---: |
| 8.1.4.1 | 1,454 | 524 |
| Main | 594 | 0 |
| Restore the inverse before removal | 514 | 0 |
| Pass the owner to the counter update | 454 | 0 |

The main and owner runs matched byte for byte across SQLite, PostgreSQL and MySQL for each version. The owner trial still
miscounts after `becomes` in a separate probe: it saves with a count of one and no profile. Main stores zero but raises on save.
Neither trial is ready. `has_many` with `:destroy` can already raise on 8.1 after a child reload; `:delete_all` updates through the owner.

**Hold HLO1.** [Further trials](https://github.com/thomasklemm/lowrail-data/blob/a18e834ec4697201aa86ebce851c569bcacab6fb/bench/upstream/merge_hunt_2026_12_30/hlo1-lock-version-20270102.tar.xz)
showed that passing the owner also writes an unsaved `profiles_count += 5` to the database. Keeping main's counter update and advancing
only the owner's in-memory version avoids both problems. It left 454 stale errors and missed none of the 4,410 conflicts on each database.
But it changes four library files and still leaves string and composite keys and custom association primary keys unresolved.

The affected row count alone is unsafe. With `primary_key: :code`, another writer can change user 1's code from `c` to `d` and
give `c` to user 2. The counter update touches one row, user 2's. Advancing user 1's version then lets a stale save overwrite the
other writer's change on all three databases. Keep the trial as evidence until a smaller approach can establish row identity.

**[HMA1](../../bench/upstream/pr-queue/items/HMA1.md) needs no locking column.** With an inverse and `dependent: :destroy`,
`User.select(:id).find(1).profile = nil` raises `MissingAttributeError` for `profiles_count` during removal. The row remains.
The full select removes the row and stores zero. On 8.1.4.1 both remove it but leave the count at one (`probes/partial.rb`).

[HMA1 trials](https://github.com/thomasklemm/lowrail-data/blob/3b86d349468c819939098fab44c294ea1e01765e/bench/upstream/merge_hunt_2026_12_30/hma1-partial-owner-20270102.tar.xz):
`partial.patch` uses the existing foreign-key update when the counter is absent. It fixes explicit removal in the SQLite reproducer.
But `build_profile(name: "new"); user.save!` still raises `MissingAttributeError` without a locking column. On main the old profile
survives. With the trial it is already gone, as on 8.1.4.1. Assigning a valid replacement runs `after_destroy` and `before_create`
before the transaction rolls back; neither ran on main. An invalid replacement raises `RecordNotSaved` instead of `MissingAttributeError`.
These checks in `probes/replacement.rb` rule out treating removal and replacement as interchangeable. Hold this trial before review.

**Hold HMA1.** [Restricting the fallback to explicit removal](https://github.com/thomasklemm/lowrail-data/blob/c796c623af5cf96d834dddc7261c61b5a89a92f1/bench/upstream/merge_hunt_2026_12_30/hma1-explicit-nil-20270102.tar.xz)
on owners without optimistic locking preserved replacement behavior. Only 96 of 7,200 cases changed on each database.
But if an `all_queries` scope hides the owner after loading the profile, the counter update matches no row. On SQLite,
PostgreSQL and MySQL the trial reported success with zero profiles and a count of one. Main raises and keeps the profile.
Clearing the inverse first instead makes `before_destroy` write to another instance: `user.save!` loses the callback's note
(`probes/callback.rb`). For the original case without locking, selecting `profiles_count` along with `id` avoids the error.

Two more counter cases stay on hold:

* Without an inverse, `a.profile.account = b; a.profile = nil` removes a row that still belongs to `a` but
  decrements `b`'s count. Neither count is right. On 8.1.4.1 only `a`'s count was wrong. This requires an unsaved reassignment.
* [61313](https://github.com/rails/rails/pull/61313) counts join rows and deletes them in separate queries. On MySQL,
  `order(:position).limit(3)` with ties left wrong counters in 65 of 200 trials, down from 200 before the merge.
  There were no misses with unique positions on main, or with ties on SQLite or PostgreSQL. A tied order does not determine which rows to delete.

### The three merges together

Ruby 4.1.0, Rails 8.1.4.1, `35ddff2427` before the range and `5c688a301d` after it. The [reproducer](../../bench/upstream/merge_hunt_2026_12_30/eighth_pass.rb)
also ran on 8-1-stable and on each side of the relevant merges. Use a disposable database only: the script replaces tables.
The probes read isolation levels from the database and compared counters with plain SQL counts.

| Check | Result |
| --- | --- |
| [61402](https://github.com/rails/rails/pull/61402), nested transactions against a model of pool isolation | All 2,000 programs per adapter matched on SQLite, PostgreSQL 17.12 and MySQL 8.4.6 (trilogy and mysql2). Before the range, 632 failed on SQLite and 642 on each other adapter. |
| 61405, `has_one` removals and replacements | 8,000 cases on SQLite and 4,000 each on PostgreSQL and MySQL. The tests distinguish the owner's counter from other counters and rows already gone. A rollback can leave a stale count in memory even when the stored count is right. |
| 61313, `has_many :through` deletions | Of 12,000 SQLite cases, 9,969 passed on main, 6,752 before the range and 5,592 on 8.1.4.1. Many others raised on all three. Of 4,000 per server database, one previously passing MySQL case regressed with a limited scope, none on PostgreSQL. |
| Both associations on one join table under pool isolation | 1,996 of 2,000 sequences passed per adapter. The other four used stale objects and already failed before the range. Reloading records gave 4,000 of 4,000 on SQLite. |

[Probes and outputs](https://github.com/thomasklemm/lowrail-data/blob/f4264fc7c37cea347767a695fe48abbe649f6d82/bench/upstream/merge_hunt_2026_12_30/eighth-pass.tar.xz).

## Not checked

* **MySQL** itself: the second to fourth pass used MariaDB, with trilogy and mysql2. The fifth used neither; the sixth ran MySQL 8.4.6. Most first-pass probes ran on SQLite only.
* **Third pass:** real apps, except where an item names one; cloud storage services; Action Text's system tests; private
  `worker_pool_stream_handler` overrides, which main no longer calls (58703); rolling deploys, where 8.1 can't read a Marshal dump of an object with
  `ActiveModel::Attributes` that main wrote. Most of the 2,437 merges were ranked by title only.
* **Fourth pass:** real apps, the full Rails suites (nothing was built), and merges after `903bb50d2a`.
* **Fifth pass:** real apps, the full Rails suites, ZJIT, `has_one :through` in the scope matrix, and merges after `ed8856da68`.
* **Sixth pass:** real apps, the full Rails suites, ZJIT, mysql2, `limits_per_record` switched on, transactions on PostgreSQL and MySQL, and 67 of 600 random
  `touch` runs that differ from before the range, whose cause I didn't look up.
* **Seventh pass:** real apps, the full Rails suites, ZJIT, mysql2, serialized attributes on PostgreSQL and MySQL, generated apps (61401), and merges after
  `35ddff2427`: 61402 (the isolation level of a pool) was on main when the pass ended.
* **Eighth pass:** real apps, full Rails suites, ZJIT, isolation across databases or threads, lost connections, Ractor and merges after
  `5c688a301d`. SQLite supports only `read_uncommitted` here. The combined mysql2 0.5.7 probe ran without prepared statements:
  with them Ruby 4.1.0 crashed in `Mysql2::Result#fields` even before the range. Cause unknown.
* **ZJIT** ran only on attributes, inline templates, callbacks, the query cache, TSD1's conditions and attribute methods during resets.
* **Ractor** changes, and rails/rails 59369 (frozen `Symbol#to_s`), which needs a Ruby below 4.1.
* `limits_per_record`, `distinct_on` and `has_json`, which are new in 8.2, except where old code reaches them.
* PostgreSQL below 17 or above it, and the SQL behind schema dumps of extensions, partitions and enums beyond the cases above.
* Many of the 630 merges were still only ranked by title; I kept no exact count. The second pass read about 110 more diffs. TSD1 had a harmless title,
  so more like it can be left.
