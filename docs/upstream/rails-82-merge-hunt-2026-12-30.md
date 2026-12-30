# Rails main, merge by merge against 8.1 (2026-12-30)

**Three merges since 2026-11-15 broke something that works on 8.1 and that nobody had reported.** One deletes rows it
shouldn't, without an error. Two have small fixes, both open upstream. The third is posted as an issue.

| | Merge | What breaks | State |
| --- | --- | --- | --- |
| **TSD1** | rails/rails 60825, 2026-12-25 | Removing a record through a `has_many :through` whose scope has an array condition on the join table also deletes its join rows outside that condition | Fix open as rails/rails 61226, [record](../../bench/upstream/tsd1/README.md) |
| **HCC1** | rails/rails 60877, 2026-12-26 | Assigning a `has_many :through` of a new record raises after its join records were built, when the join model counter-caches the owner | Fix open as rails/rails 61222, [record](../../bench/upstream/hcc1/README.md) |
| Array enums | rails/rails 54605, 2026-12-21 | With `load_defaults 8.2`, `Model.roles` in a class body loads the schema, so eager loading fails without a database | Posted as rails/rails 61208 |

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

## Not checked

* **MySQL and MariaDB**, all of it. Most probes ran on SQLite only.
* **ZJIT** ran only on attributes, inline templates, callbacks, the query cache and TSD1's conditions.
* **Connections and pools:** reconnects, pinned and reaped connections, async queries and `load_async` were read at most, not probed. They are the
  largest untested group, about 80 merges.
* **Ractor** changes, and rails/rails 59369 (frozen `Symbol#to_s`), which needs a Ruby below 4.1.
* **Schema:** migrations, schema dumps and constraints, about 50 merges.
* `limits_per_record`, `distinct_on` and `has_json`, which are new in 8.2, except where old code reaches them.
* Many of the 630 merges were ranked by title only; I kept no exact count. TSD1 had a harmless title, so more like it can be left.
