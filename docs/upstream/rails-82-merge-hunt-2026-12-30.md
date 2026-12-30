# Rails main, merge by merge against 8.1 (2026-12-30)

**Three merges since 2026-11-15 broke something that works on 8.1 and that nobody had reported.** One deletes rows it
shouldn't, without an error. Two have small fixes, one merged and one open. The third is posted as an issue.

| | Merge | What breaks | State |
| --- | --- | --- | --- |
| **TSD1** | rails/rails 60825, 2026-12-25 | Removing a record through a `has_many :through` whose scope has an array condition on the join table also deletes its join rows outside that condition | Fix merged as rails/rails 61226, [record](../../bench/upstream/tsd1/README.md) |
| **HCC1** | rails/rails 60877, 2026-12-26 | Assigning a `has_many :through` of a new record raises after its join records were built, when the join model counter-caches the owner | Merged as rails/rails 61222, [record](../../bench/upstream/hcc1/README.md) |
| Array enums | rails/rails 54605, 2026-12-21 | With `load_defaults 8.2`, `Model.roles` in a class body loads the schema, so eager loading fails without a database | Posted as rails/rails 61208 |

A [second pass](#second-pass-connections-schema-and-writes) over connections, schema and writes found two older ones on PostgreSQL: **GRO1** and **TGC1**.
Their fixes are rails/rails 61228 (merged) and 61229 (open). A [third pass](#third-pass-frameworks-outside-active-record) over the other frameworks,
back to the start of 8.2, found eleven more and one fault in a new option.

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

* **rails/rails 58469** (2026-08-13): `reset_column_information` on a model with live records removes `alias_attribute` methods, and
  overrides that call `super` raise `NoMethodError`. Keeping the methods until they are regenerated restores 8.1, but fails two Rails tests that
  assert the removal. Not built, not reported upstream.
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
| **[GBD1](../../bench/upstream/gbd1/README.md)** | 57140 | `body:` on a GET test request goes into the URL | Held |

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

## Not checked

* **MySQL** itself: the second and third pass used MariaDB, with trilogy and mysql2. Most first-pass probes ran on SQLite only.
* **Third pass:** real apps, except where an item names one; cloud storage services; Action Text's system tests; private
  `worker_pool_stream_handler` overrides, which main no longer calls (58703); rolling deploys, where 8.1 can't read a Marshal dump of an object with
  `ActiveModel::Attributes` that main wrote. Most of the 2,437 merges were ranked by title only.
* **ZJIT** ran only on attributes, inline templates, callbacks, the query cache and TSD1's conditions.
* **Ractor** changes, and rails/rails 59369 (frozen `Symbol#to_s`), which needs a Ruby below 4.1.
* `limits_per_record`, `distinct_on` and `has_json`, which are new in 8.2, except where old code reaches them.
* PostgreSQL below 17 or above it, and the SQL behind schema dumps of extensions, partitions and enums beyond the cases above.
* Many of the 630 merges were still only ranked by title; I kept no exact count. The second pass read about 110 more diffs. TSD1 had a harmless title,
  so more like it can be left.
