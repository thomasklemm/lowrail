# Real Rails apps' own suites on Rails main, round of 2026-12-29

The apps' suites found seven new Rails regressions, and reviews of our fixes found four more cases that no app hits. HMT1,
SAR1, HMT2, PLK1 and TWG1 are merged (rails/rails 61165, 61183, 61184, 61185 and 61200). The author of AJK1's change
fixed it himself in rails/rails 61168, merged on 2026-12-30. OP9's fix is merged as
rails/rails 61221, CSR1's as 61225. HMT3 and RDO1 are recorded without a fix of ours.
DS1 from November still stops Discourse, and its fix is open there. We attribute every other main-only failure to a
deliberate change, a gem, or an app's use of private API.

This repeats [the round of 2026-11-04](app-suites.md) before the 8.2 beta. Rails main `71e53a6a1e` (2,163 commits later)
runs against 8-1-stable `db792e9640` (8.1.4.1), each app at its default branch's head of 2026-12-29. Both trees use the same
Ruby and the same bundle, apart from Rails and what it requires. 8-1-stable runs twice as the control. A failure counts if
it shows in both runs on main and in neither on 8-1-stable. Manifest:
[round-app-suites-2026-12-29.yml](../../bench/upstream/readiness/round-app-suites-2026-12-29.yml), run with the
[readiness runner](readiness.md); raw runs:
[71e53a6a1e.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/123f9b7a96553774a579cff00f114e2977369ac7/bench/upstream/readiness/round-app-suites-2026-12-29/71e53a6a1e.tar.xz).

Classes, as before: (a) Rails regression, (b) deliberate change, (c) a gem that is incompatible with main, (d) the app's own
use of private API. Compatibility fixes for (b) to (d) wait for the beta and are only recorded here.

Decidim, Zammad, Lago and OpenProject ran a day later on the same two Rails commits, each at its head of 2026-12-30. Manifest:
[round-app-suites-2026-12-29-four.yml](../../bench/upstream/readiness/round-app-suites-2026-12-29-four.yml); raw runs:
[71e53a6a1e.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/1e5460d26085891f0f608b800f299dffbbdf8638/bench/upstream/readiness/round-app-suites-2026-12-29-four/71e53a6a1e.tar.xz).

Main `f9c05d0874` ran again on 2026-12-30, alone and with our 30 open fixes: [our fixes together](our-fixes-2026-12-30.md).

## Results

Shims change only the main tree, so that the suite can show what a boot failure or one large group hides.

| App | Ruby | Tests | 8-1-stable ×2 | main ×2 | Failing only on main |
|---|---|---|---|---|---|
| Redmine `f4920e4a71` | 4.0.10 | 6,227 | clean | doesn't boot (S1); shimmed 1 | S1 |
| Lobsters `3e3dd89f56` | 4.1.0 | 1,091 | clean | doesn't load (activerecord-typedstore 1.6.0); clean with that gem's main | A59-1 (c) |
| Mastodon `aa681189f3` | 4.1.0 | 8,006 | clean | 255; shimmed 30 | M1, `Vary`, timestamps, enum, `build_batch_orders` |
| rubygems.org `be33406885` | 4.1.0 | 6,023 | clean | 25, and 2 under one seed | AJK1 (18), assertions, join alias, timestamps |
| Spree core `c16c104eb5` | 4.0.10 | 13,737 | 1 on both | 74 | SP1 (68), HMT1 (2), 4 others |
| Spree api, the same commit | 4.0.10 | 8,419 | clean | 4 | SP1, SP2, `bypass_local_cache` |
| Sure `d10935d839` | 4.1.0 | 26,069 | 14 on both (RuboCop) | doesn't boot (S1); shimmed 1,380; with the SU2 and SU5 shims too 67 | SU2 to SU5, `button_to`, others below |
| Chatwoot `efb09ab1ba` | 4.0.10 | 9,172 | 14 and 17 | doesn't load (c); shimmed 246; with three more shims 30 | CW2 (145), `rails-ujs.js` (57), SU5, others below |
| Loomio `e644eea096` | 4.0.10 | 4,479 | not run; 7 on both on its own Rails main (below) | the same 7, and 1 under one seed | none |
| Forem `b0dedf30f1` | 3.3.13 | 17,747 | 34 and 32 | doesn't boot; shimmed 1,851 and 1,849 | deprecations its tests raise (1,703), FO3 (54), SAR1 (37, and 2 under one seed), others below |
| Discourse `ad9399910c` | 4.1.0 | 34,617 | 85 and 86 | doesn't seed (DS1); shimmed 114 on both | PLK1 (1), timestamps (9), DS3 (5), `update_all` (5), others below |
| Solidus core `1b847ce6b1` | 4.1.0 | 4,576 | clean | doesn't load (WSR1); clean with `active_support` required first | WSR1 (c, d) |
| Solidus api, the same commit | 4.1.0 | 753 | clean | 1 | SO1 (b) |
| Decidim `82cb47d039` | 4.0.10 | 11,743 | 22 on both (browser specs) | 50 on both, the same 22 included | DC4 (14), DC5, DC6, CW3, CW5, others below |
| Zammad `f24e1084e2` | 4.0.10 | 25,478 | 18 on both | doesn't boot; shimmed 40 on both | TWG1 (1), ZM2 (16), ZM3 to ZM5, CW3 |
| Lago `39073b4bb0` | 4.0.10 | 55,914 | 148 and 172 (with the savepoint shim below) | doesn't load; shimmed 275 and 300 | LA2 (79), ZM2 (27), timestamps (9, and 2 under one seed), LA3 (5), others below |
| OpenProject `e2a9a564fc` | 4.0.10 | 68,409 | 64 and 28 | doesn't boot (OP9); shimmed 686 and 652 | OP10 (411), removed test hooks (180), OP-AJ-2 (6), timestamps (5), AR-3 (4), PLK1 (3), CSR1 (1), others below |

## Regressions

**HMT1 (a): a `has_many :through` stays empty after a check on a new owner.** 66a63fcd9 (rails/rails 60877). Checking `size`,
`empty?`, `include?` or the ids of an unsaved record's association marks it as loaded, and associations it goes through too,
so rows inserted after the save are missed until a reload. 2 Spree specs. Merged as 4142bf185a (rails/rails 61165);
[record](../../bench/upstream/hmt1/README.md), [repro](../../bench/upstream/app_suites/through_loaded_on_new_record.rb).

**PLK1 (a): `pluck` and `ids` do the same to every empty collection of a new owner**, plain `has_many` included. cdbac993d
(rails/rails 58372) reads them from memory on purpose; that this marks the collection as loaded is a side effect nobody
mentions. 1 Discourse spec: a post keeps showing an image that one of its editors may not embed. Merged as d9dbdddcbe
(rails/rails 61185). 3 OpenProject specs fail on it too: its project copy form plucks an empty collection, then builds
records, and `find_each` yields those unsaved records, where 8.1 yields none; `update_column` on one raises
([repro](../../bench/upstream/app_suites/find_each_on_new_owner.rb)). The three pass on our pin when a shim applies the
merged fix's rule; we didn't run OpenProject on a commit that contains the fix. If the records are built before the `pluck`,
main still marks the collection as loaded and yields them. We leave that alone: 58372 reads built records on purpose.
[Record](../../bench/upstream/plk1/README.md), [repro](../../bench/upstream/app_suites/pluck_on_new_owner.rb).

**SAR1 (a): `store_accessor` on a loaded model removes the attribute methods of existing records.** a694d7683 (rails/rails
60769). Until the model generates them again, an override that calls `super` raises. 37 Forem specs, and 2 more under one
seed. Merged as 717325ac7a (rails/rails 61183). [Record](../../bench/upstream/sar1/README.md),
[repro](../../bench/upstream/app_suites/store_accessor_on_loaded_model.rb).

**HMT2 (a): changed or cleared keys.** Also 66a63fcd9; found by review, no app hits it. A new owner's `has_many :through`
raises `NoMethodError` when a built join record's polymorphic type was cleared, and can return the old rows when a
`belongs_to` key on the way was changed or cleared. Merged as 0ff2de3b27 (rails/rails 61184).
Repros: [stale_keys.rb](../../bench/upstream/hmt1/stale_keys.rb),
[stale_keys_nested.rb](../../bench/upstream/hmt1/stale_keys_nested.rb); [record](../../bench/upstream/hmt1/README.md).

**HMT3 (a, held): preset ids.** Split from HMT2, the same commit and `stale_keys.rb`. Through a new record that already has an
id, the association runs a query, misses rows inserted after the save, and raises under strict loading. No app hits it.
rails/rails 58877 (open) fixes the strict-loading half.

**AJK1 (a): splatting `job.arguments` passes the keyword arguments as a positional Hash.** 9b973bf12 (rails/rails 60468)
keeps them in a Hash subclass without the `ruby2_keywords` flag. 18 rubygems.org tests, and Solid Queue 1.7.2's concurrency
keys. The author of that change fixed it in rails/rails 61168 (merged on 2026-12-30), which sets the flag again while Ruby honors it; our
own fix is held. rubygems.org's caller also has an open pull request of ours (queue item RGW1).
[Record](../../bench/upstream/ajk1/README.md), [repro](../../bench/upstream/app_suites/job_arguments_splat.rb).

**TWG1 (a): a time in the hour that daylight saving time skips can land ten years later.** 6b2c1939d2 (rails/rails 59475)
moves such a time by the gap's length as a plain number, and adding 3600 to a `DateTime` adds days.
`TimeWithZone.new(nil, zone, datetime)` returns 2036 for 2026; the usual methods, such as `in_time_zone` and `change`, are
right. icalendar uses this constructor for local date-times with a TZID, and 1 Zammad spec fails. Merged as acf5ef6405
(rails/rails 61200).
[Record](../../bench/upstream/twg1/README.md), [repro](../../bench/upstream/app_suites/time_with_zone_gap_datetime.rb).

**OP9 (a, fixed by rails/rails 61221): `define_attribute_method` in a class body needs the model's table.** d74214f745, in rails/rails 59141,
looks up the attribute's position in the schema before it defines the methods. If the table doesn't exist yet it raises
`StatementInvalid`, and in an abstract class without one `TableNotSpecified`; 8.1 and the commit's parent define the methods.
OpenProject does this at boot for its virtual attributes, so on main it can't create a new database. The commit's message
says that such a call has no slot yet and that it now waits for the schema, so needing the slot is deliberate. It doesn't
mention that this raises without a table. The `ArgumentError` for a name that isn't an attribute is deliberate too (A59-1).
Main has since gained methods that define accessors by name, so a missing slot no longer has to load the schema. Our fix,
7098b890b4 on Thomas's fork, defines the methods by name while the schema isn't loaded; the same change as a shim gives
OpenProject its database. Until the schema loads, an unknown name is then accepted in some cases, as on 8.1.
[Record](../../bench/upstream/op9/README.md),
[repro](../../bench/upstream/app_suites/define_attribute_method_without_table.rb).

**RDO1 (a, recorded only): `attr_readonly` after `define_attribute_method` no longer raises on assignment.** 0f6c0a05e2
(rails/rails 59191) builds the check into the generated writer, and a writer defined before `attr_readonly` stays without it.
The assignment is accepted and dropped on save, where 8.1 raises `ReadonlyAttributeError`. The other order raises, and so
does `record[:title] =`. Astra confirmed it as a regression: 59191 accepts only that a later change of the setting has no
effect. Found by OP9's review; no app in the round hits it. [Repro](../../bench/upstream/op9/readonly.rb).

**CSR1 (a, merged as rails/rails 61225): omniauth-rails_csrf_protection raises `NameError` when it checks a token.** Its verifier includes
`ActionController::RequestForgeryProtection` in a class that isn't a controller. On a protected POST, the token fallback
raises before it checks the token if `Sec-Fetch-Site` is missing or `none`, so OmniAuth rejects a sign-in with a valid
token. Since f5a1915f1d (rails/rails 56350) that path logged through `logger`, and since daa6fae399 (56355) it reports an
event with `action_name`; the class has neither. Rails defaults to the fallback, `:header_or_legacy_token`, before
`load_defaults 8.2` and to `:header_only` with it. These are defaults, not a guarantee: an app that requires the verifier
after it set `:header_only` gets the token strategy back. With `:header_only`, a request over HTTPS without the header is
rejected without a `NameError`. 49a01061fb (rails/rails 59715) repaired another break of the same gem and explicitly
supports this verifier outside a controller, so we class it (a). The gem's open pull request 31 works around it by defining
`action_name`. 1 OpenProject spec fails; six other apps here lock the gem's 2.0.1.
Our fix sends the event without an action name. [Record](../../bench/upstream/csr1/README.md),
[repro](../../bench/upstream/app_suites/csrf_token_outside_controller.rb).

**LA1 (b, with an effect nobody mentions): a negative enum scope no longer uses a partial index.** d81fbf33bc
(rails/rails 55912, CHANGELOG and upgrade guide) makes `not_paid` include rows with NULL: its SQL went from `!= 1` to
`!= 1 OR … IS NULL`, and c08989565f (rails/rails 55954) made that `IS DISTINCT FROM 1`. PostgreSQL can't match either
form to an index declared `WHERE payment_status <> 1`, even when the column is NOT NULL and the rows are the same. In
the repro, 300,000 rows on PostgreSQL 15 and 18, the plan goes from the partial index to a sequential scan; the commit's
parent still uses the index. 1 Lago spec asserts the index of its overdue-invoice job. The pull requests, their reviews
and the guide don't mention indexes. Rails could keep `!=` for a NOT NULL column, but that would also change which rows
the scope matches through a left join, so it needs a maintainer's decision. An app can declare its index with `IS
DISTINCT FROM`. [Repro](../../bench/upstream/app_suites/enum_not_scope_partial_index.rb).

**LA2 (b, not announced): `Rails.cache.redis` is another client.** 5843a7b7f2 (rails/rails 57004) moved `RedisCacheStore`
from the redis gem to redis-client, on purpose. Its public but undocumented reader `redis` used to give a `Redis` client, or
a pool of them. It now gives a `RedisClient`, which has no `get`, `set`, `incrby` or `exists?`, only `call`. The CHANGELOG,
the upgrade guide and the pull request's discussion don't warn apps that use `Rails.cache.redis` about it; the CHANGELOG says
the change "shouldn't be noticeable unless the cache is configured with the `:redis` argument". 79 Lago specs fail on it,
mostly in its wallet reservation counter. GitHub's code search finds `Rails.cache.redis` in 207 Ruby files, Forem, Canvas and
dd-trace-rb among them. It needs an entry in the upgrade guide, not a change to Rails: a documentation lead, not built (decided 2026-12-30). An app calls `client.call("INCRBY",
key, amount)` instead, also on a pipeline; raw `EXPIRE` and `EXISTS` return 1, not true. Passing `redis: Redis.new(…)` keeps
the old client until Rails 8.3, but gives a `DeprecatedRedisCacheStore`, which fails a check such as Lago's
`is_a?(ActiveSupport::Cache::RedisCacheStore)`. [Repro](../../bench/upstream/app_suites/redis_cache_store_reader.rb), checked
on the commit and its parent.

**On the stable branches: nested transactions skip an adapter's `create_savepoint`.** aaaafbc7ff on 8-1-stable (rails/rails
60349, backported in 60352) and 3df91bfc9c on 8-0-stable came after the November releases, so no release has them. They send
`SAVEPOINT` to the database even when the adapter overrides the method, as clickhouse-activerecord does, and over 1,000 Lago
specs failed on 8-1. 75a59b3259 (rails/rails 61174) fixed main after our pin. **A release cut from today's 8-1-stable needs
61181 or an equivalent fix, and one from 8-0-stable needs 61182**; both are open. Shimmed here.

## New since November, not regressions

| App | Failures | Cause on main | Class |
|---|---|---|---|
| rubygems.org | 1 | An unused `includes` no longer takes a table alias, so the join is named `rubygems` instead of `rubygems_dependencies`, which the app's `where(rubygems_dependencies: …)` relies on. 31de9092c (rails/rails 59782, CHANGELOG), [repro](../../bench/upstream/app_suites/joins_scope_references_alias.rb) | b |
| rubygems.org | 4 | `assert_no_changes` and `assert_no_difference` raise `ArgumentError` for a record or a nested Array, which 8.1 never evaluated as intended. 7d25c6347 (CHANGELOG) | b |
| Spree core | 1 | `update!` rolled back in a savepoint leaves the record dirty, as `save!` did on 8.1. 5d4b65a75 | b |
| Spree core | 2 | `Rails.event.debug_mode` follows the log level, so subscribers in test also get SQL events. 166f248c8; the specs pass with it off | b |
| Spree core | 1 | marcel 2.1.0 identifies the spec's zip as a Word document | c |
| Spree api, Sure | 1, 2 | Tests call `LocalCache`'s private `bypass_local_cache`. 4f594320e | d |
| Sure | 40 | `button_to` snapshots: the form gains `accept-charset="UTF-8"`, hidden fields come first, and the attribute order changes. 87f14c57f (rails/rails 50312, CHANGELOG) | b |
| Sure | 7 | `update_all` raises on a distinct relation. dd6f4fc2b (rails/rails 60574, CHANGELOG) | b |
| Sure | 2 | `errors.added?(:x, :taken, value:)` is false because the error now carries `existing_id`. rails/rails 55826 (CHANGELOG), [repro](../../bench/upstream/app_suites/uniqueness_added.rb) | b |
| Sure | 1 | `find_by` on a downcased encrypted attribute finds a legacy plaintext row. The test documents the old miss as a known limitation. 286003ac1 (rails/rails 60329) | b |
| Sure | 1 | The test expects an empty stderr and gets the `exec_update` deprecation | b |
| Mastodon | 7 | Calls the private `build_batch_orders`. 557f0a9e4a | d |
| Solidus core | load | Requires `active_support/core_ext/class/attribute` without `active_support` first, which worked on 8.1. dd3407e70 (rails/rails 61069) removed the `weak_set` require on purpose, and the guide says to load `active_support` first (61070). The released sucker_punch 3.3.0 and enumerate_it 4.2.1 stop the same way when loaded alone. [Repro](../../bench/upstream/app_suites/class_attribute_alone.rb), queue item WSR1 | c, d |
| Discourse | load | Action Mailer no longer loads Active Job, so rspec-rails skips its job matchers and the rspec-mocks file that Discourse's spec support expects. 1897e3587 (CHANGELOG, upgrade guide) | b |
| Chatwoot | boot | Devise 4.9.4 passes positional Hashes to the route methods. 87f3e47cd (rails/rails 60573, CHANGELOG); Devise 5.0.4 is fixed | c |
| Chatwoot | 57 | The super admin layout loads `rails-ujs.js`, which Action View no longer ships. 6abacb3160 (rails/rails 57157). Deliberate per the pull request, but neither the CHANGELOG nor the upgrade guide says so | b |
| Chatwoot | 2 | administrate 1.0.0's search calls `String#mb_chars`, deprecated in 8.1 and removed in 76f770fd0 (CHANGELOG). Its main is fixed, unreleased | c |
| Chatwoot | 9 | Overrides the private `ActiveJob::LogSubscriber#args_info`. dbc3a5d6d5 | d |
| Chatwoot | 6 | Specs stub `GlobalID::Locator.locate`; Active Job calls `Locator.fetch`. 52306a97c (rails/rails 57742, CHANGELOG) | d |
| Chatwoot | 6 | rspec-rails 8.1.2 looks for the old `connection_class`; fixed on its main | c |
| Forem | 3 | The `verify_authenticity_token` deprecation raises in its test environment | b |
| Forem | 1 | A spec stubs `protect_against_forgery?`; `token_tag` and `csrf_meta_tags` ask `embed_authenticity_token?`. c82ad5f78 (CHANGELOG) | b |
| Forem | 1 | JSON responses are no longer HTML-escaped, even with `escape_json_responses = true`. 1178b2870 (CHANGELOG, upgrade guide) | b |
| Forem | 6 | Uses the `:nodoc:` session class, now `ActionDispatch::Http::Session`. 7105d5af0 | d |
| Discourse | 5 | `uploads.rake` calls `update_all` on a distinct relation. dd6f4fc2b (rails/rails 60574, CHANGELOG) | b |
| Discourse | 1 | `lock!` raises after `update!` was rolled back in a savepoint, because the record stays dirty, as after `save!` on 8.1. 5d4b65a75 | b |
| Discourse | shimmed | Logged-in requests call the private `build_bind_attribute` (4f1ff11da) and `join_primary_key` (4af9822fa) and override `permitted_scalar_filter` (25f623d9b) | d |
| Decidim | boot | With 8.2 defaults, reading the values of an enum declared with an Array loads the schema, so the app can't boot before its database exists. 1cf7b95c50 (rails/rails 54605, CHANGELOG, upgrade guide) | b |
| Decidim | 1 | `with_lock` yields the transaction, and the spec passes a lambda without parameters as the block. d10fc7d7b7 (rails/rails 56334, CHANGELOG) | b |
| Decidim | 2 | `clear_active_connections!` empties the query cache but no longer switches it off inside a unit of work. f58211f6f1 (rails/rails 59018). The spec writes through `raw_connection` and then reads a cached result; on 8-1 it fails too, and passes when rspec-retry runs it again without the cache | b |
| Zammad | boot | `show_exceptions = false` raises at boot (CHANGELOG, upgrade guide). The error advises `:none`, but 8.1 treats `false` as `:all`, so 1 spec that expects a 404 page fails with the advised value | b |
| Lago | load | clickhouse-activerecord 1.6.7 requires `arel/visitors/to_sql` alone, which needs Arel loaded first since it autoloads. d1598cc763 (rails/rails 59468), [repro](../../bench/upstream/app_suites/arel_partial_require.rb). The gem also lacks 8.2's query API; its open pull request 259 ports it | c |
| Lago | hangs | DatabaseCleaner 2.2.2 rolls back every connection of the pool. When the pool's reaper is using one, main raises, and the example's transaction stays open. 8.1 let it pass. A later cleanup then takes table locks inside it, and the process waits for itself forever: 2 of 6 processes in one run. 654f756d5a (rails/rails 60621, deliberate), [repro](../../bench/upstream/app_suites/database_cleaner_held_connection.rb); shimmed here | c |
| Lago | 1 | A mail's keyword arguments are enqueued as `kwargs:`, which rspec-rails 8.1.2's `have_enqueued_mail` drops. ff039b8e7f; fixed on rspec-rails' main | c |
| Lago | 5 | LA3: specs count or filter uniqueness checks by their SQL, which now selects the id instead of `1 AS one`. 03a3ed8397 (rails/rails 55826, CHANGELOG) | b |
| Lago | 1 | `restrict_with_error` adds `association_name` to the error's details. 55c4e31168 (CHANGELOG) | b |
| Lago | 4 | The gem's pull request 259, used as the shim: its `execute` lacks the `format:` and `settings:` of 1.6.7 (3), and it retries a read before Rails does, so a query is sent three times (1) | c |
| Lago | boot | bullet 8.1.3 refuses 8.2 (8.3.1 accepts it), and awesome_print calls the removed `colorize_logging` | c |
| Lago | boot | Calls `ActiveJob::LogSubscriber.detach_from`. dbc3a5d6d5 | d |
| OpenProject | 411 | OP10: overrides the private `build_arel(aliases)`, which now also takes the tables. f00a804cf7. Its historic work package queries all go through it | d |
| OpenProject | 3 | Jobs whose `initialize` skips `super` have no arguments, and `perform_now` now reads the last one. 9b973bf12 | d |
| Chatwoot | 1 | A spec stubs the connection's `exec_update`, which `update_all` no longer calls (from reading, not bisected) | d |

## Findings of November

| Finding | Now |
|---|---|
| S1 `Rack::Sendfile` missing from the default stack | Still stops Redmine and Sure at boot; in the upgrade guide |
| S2 `link_to` outside `UrlHelper` | Gone: e5f75f089 (rails/rails 59995) |
| L1 rspec-rails and the frozen `default_url_options` | Gone with rspec-rails 8.1.2 |
| L2 empty `to_param` | Gone: rails/rails 59625 |
| SP1 writing to the frozen `default_url_options` | Still 68 Spree core and 2 api failures; in the upgrade guide |
| SP2 new Canadian time zones | Still 1 Spree api and 2 Lago failures (b) |
| SU1 anonymous cache store | Gone: rails/rails 59640 |
| SU2 array SQL arguments as binds | Still most of Sure's failures, and shimmed in Lago (b) |
| SU3 foreign keys re-checked on PostgreSQL 18.4+ | Still 3 in Sure (b) |
| SU4 `redis-client` floor | Still 10 in Sure, and stops Lago (c) |
| SU5 activerecord-import's `validation_context=` | Still in Sure (2.2.0) and Chatwoot (2.1.0) (c) |
| R1 `GetIp#filter_proxies` | Gone: 0929476d3 |
| M1 `build_bind_attribute` | Still 226 in Mastodon (d) |
| `Vary: Sec-Fetch-Site` | Still in Mastodon (b); rails/rails 59500 open |
| `precision: nil` timestamps | Still in Mastodon, rubygems.org, Chatwoot, Decidim (4), Zammad (1), Lago and OpenProject (5) (CW3) (b) |
| Enum error lists the valid values | Still 1 in Mastodon and 2 in OpenProject (b) |
| CW1 empty `where` | Gone: rails/rails 59642 |
| CW2 `Resolver#_find_all` | Still over 140 in Chatwoot (d); rails/rails 59644 was closed |
| CW4 params in the query string of a JSON GET | Still 2 in Chatwoot (b) |
| CW5 polymorphic type written again on save | Still 2 in Chatwoot and 4 in Decidim (b?): nothing documents that it overwrites a type assigned separately |
| F1 (Forem) | Gone: Forem's schema loads and the repro passes |
| DS1 (Discourse) a two-column `foreign_key` in the chat plugin | Still stops the seeding (a, held): 8.1 silently returned nothing. Fix open as discourse/discourse 45658; shimmed here |
| SO1 attachments analyzed before validation | Still 1 in Solidus api (b) |
| DS2 | Gone: rails/rails 59595 |
| DC1 (Decidim) `FormTagHelper` without `token_tag` | Gone: the repro and the suite pass |
| DC2, DC3 (Decidim) | Not in the suite's failures any more |
| ZM1 (Zammad) `build_bind_attribute` with a column name | Still there (d); shimmed |
| ZM2 rspec-rails channel specs | Still 16 in Zammad and 27 in Lago with rspec-rails 8.1.2 (c) |
| ZM3 `ActionCable::Connection` internals moved to the server | Still 1 in Zammad, now over `TaggedLoggerProxy` (d) |
| ZM4 retries leave the job data alone | Still 1 in Zammad (b) |
| ZM5 Active Job's log subscriber hooks | Still 1 in Zammad (d) |
| DC4 `Time.zone` is frozen and can't be stubbed | Still 14 in Decidim and 1 in OpenProject (b) |
| DC5 `pluck` on a new owner reads the built records | Still 1 in Decidim (b) |
| DC6 JSON as the message serializer under 8.2 defaults | Still 2 in Decidim (b) |
| OP1, OP8 (OpenProject) | Gone: rails/rails 59661 and 59662; the app boots without the OP1 shim and OP8's specs pass |
| OP2 to OP6, SP1 (OpenProject) | Shimmed, so not counted again (c, d); OP3's `validation_context=` is still missing |
| OP7 with_advisory_lock's try-locks | Still 2 in OpenProject (c) |
| Active Job's removed test hooks | Still 180 in OpenProject (d) |
| OP-AJ-1, OP-AJ-2 | Still 2 and 6 in OpenProject (b) |
| PI2, PI3 (private app) | Not rechecked |
| Positional `Arel::Table.new` | Only warns: rails/rails 59574 |

## Not run

* **Loomio on 8-1-stable.** Its activestorage-hotcell-client 1.2.0 needs Rails 8.2, so its base is the main its lock names,
  `24b33779f4`, 199 commits before our pin. A regression older than that wouldn't show.
* **System and browser specs** of every app, and Forem on a Ruby 4: its `ddtrace` caps Ruby below 3.4.
* **What a shim hides.** Shims replace code that fails on main, so a second cause behind the same code wouldn't show. The same goes for a large
  group: OpenProject's 411 examples stop at `build_arel`, so what they check after it is untested.
