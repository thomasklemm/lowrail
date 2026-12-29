# Real Rails apps' own suites on Rails main, round of 2026-12-29

Two regressions on main reach real apps' suites. HMT1 is open as rails/rails 61165. AJK1 is fixed in its callers instead.
Everything else that fails only on main is a deliberate change, a gem, or an app's use of private API.

This repeats [the round of 2026-11-04](app-suites.md) before the 8.2 beta. Rails main `71e53a6a1e` (2,163 commits later)
runs against 8-1-stable `db792e9640` (8.1.4.1), each app at its default branch's head of 2026-12-29. Both trees use the same
Ruby and the same bundle, apart from Rails and what it requires. 8-1-stable runs twice as the control. A failure counts if
it shows in both runs on main and in neither on 8-1-stable. Manifest:
[round-app-suites-2026-12-29.yml](../../bench/upstream/readiness/round-app-suites-2026-12-29.yml), run with the
[readiness runner](readiness.md); raw runs: RAWRUNS.

Classes, as before: (a) Rails regression, (b) deliberate change, (c) a gem that is incompatible with main, (d) the app's own
use of private API. Compatibility fixes for (b) to (d) wait for the beta and are only recorded here.

## Results

SUMMARYTABLE

## Regressions

**HMT1 (a): a `has_many :through` stays empty after an empty read on a new owner.** 66a63fcd9 (rails/rails 60877). Checking
`size`, `empty?`, `include?` or the ids of an unsaved record's association marks it as loaded, so rows inserted after the
save are missed until a reload. 2 Spree specs. The fix is open as rails/rails 61165;
[record](../../bench/upstream/hmt1/README.md), [repro](../../bench/upstream/app_suites/through_loaded_on_new_record.rb).

**AJK1 (a): splatting `job.arguments` passes the keyword arguments as a positional Hash.** 9b973bf12 (rails/rails 60468)
keeps them in a Hash subclass without the `ruby2_keywords` flag. 18 rubygems.org tests, and Solid Queue 1.7.2's concurrency
keys. Removing the flag was deliberate and nothing else on main uses it, so the reviewed fix is held and the callers are fixed
instead: Solid Queue has its own pull request, and rubygems.org's is queue item RGW1.
[Record](../../bench/upstream/ajk1/README.md), [repro](../../bench/upstream/app_suites/job_arguments_splat.rb).

## New since November, not regressions

| App | Failures | Cause on main | Class |
|---|---|---|---|
| rubygems.org | 1 | A join gets another alias when `joins` and `references` name the same table; the app's SQL string names the old one. 31de9092c (rails/rails 59782, CHANGELOG), [repro](../../bench/upstream/app_suites/joins_scope_references_alias.rb) | b |
| rubygems.org | 4 | `assert_no_changes` and `assert_no_difference` raise `ArgumentError` for a record or a nested Array, which 8.1 never evaluated as intended. 7d25c6347 (CHANGELOG) | b |
| Spree core | 1 | `update!` rolled back in a savepoint leaves the record dirty, as `save!` did on 8.1. 5d4b65a75 | b |
| Spree core | 2 | `Rails.event.debug_mode` follows the log level, so subscribers in test also get SQL events. 166f248c8; the specs pass with it off | b |
| Spree core | 1 | marcel 2.1.0 identifies the spec's zip as a Word document | c |
| Spree api, Sure | 1, 2 | Tests call `LocalCache`'s private `bypass_local_cache`. 4f594320e | d |
| Sure | 40 | `button_to` snapshots: attribute order, no `accept-charset`. 87f14c57f (rails/rails 50312, CHANGELOG) | b |
| Sure | 7 | `update_all` raises on a distinct relation. dd6f4fc2b (rails/rails 60574, CHANGELOG) | b |
| Sure | 2 | `errors.added?(:x, :taken, value:)` is false because the error now carries `existing_id`. rails/rails 55826 (CHANGELOG), [repro](../../bench/upstream/app_suites/uniqueness_added.rb) | b |
| Sure | 1 | `find_by` on a downcased encrypted attribute finds a legacy plaintext row. The test documents the old miss as a known limitation. 286003ac1 (rails/rails 60329) | b |
| Sure | 1 | The test expects an empty stderr and gets the `exec_update` deprecation | b |
| Mastodon | 7 | Calls the private `build_batch_orders`. 557f0a9e4a | d |
| Chatwoot | boot | Devise 4.9.4 passes positional Hashes to the route methods. 87f3e47cd (rails/rails 60573, CHANGELOG); Devise 5.0.4 is fixed | c |
| Chatwoot | 57 | The super admin layout loads `rails-ujs.js`, which Action View no longer ships. 6abacb3160 (rails/rails 57157). Neither the CHANGELOG nor the upgrade guide says so | b |
| Chatwoot | 2 | administrate 1.0.0's search calls `String#mb_chars`, deprecated in 8.1 and removed in 76f770fd0 (CHANGELOG). Its main is fixed, unreleased | c |
| Chatwoot | 9 | Overrides the private `ActiveJob::LogSubscriber#args_info`. dbc3a5d6d5 | d |
| Chatwoot | 6 | Specs stub `GlobalID::Locator.locate`; Active Job calls `Locator.fetch`. 52306a97c (rails/rails 57742, CHANGELOG) | d |
| Chatwoot | 6 | rspec-rails 8.1.2 looks for the old `connection_class`; fixed on its main | c |
| Chatwoot | 1 | A spec stubs the connection's `exec_update`, which `update_all` no longer calls (from reading, not bisected) | d |

## Findings of November

| Finding | Now |
|---|---|
| S1 `Rack::Sendfile` missing from the default stack | Still stops Redmine and Sure at boot; in the upgrade guide |
| S2 `link_to` outside `UrlHelper` | Gone: e5f75f089 (rails/rails 59995) |
| L1 rspec-rails and the frozen `default_url_options` | Gone with rspec-rails 8.1.2 |
| L2 empty `to_param` | Gone: rails/rails 59625 |
| SP1 writing to the frozen `default_url_options` | Still 68 Spree core and 2 api failures; in the upgrade guide |
| SP2 new Canadian time zones | Still 1 Spree api failure (b) |
| SU1 anonymous cache store | Gone: rails/rails 59640 |
| SU2 array SQL arguments as binds | Still most of Sure's failures (b) |
| SU3 foreign keys re-checked on PostgreSQL 18.4+ | Still 3 in Sure (b) |
| SU4 `redis-client` floor | Still 10 in Sure (c) |
| SU5 activerecord-import's `validation_context=` | Still in Sure (2.2.0) and Chatwoot (2.1.0) (c) |
| R1 `GetIp#filter_proxies` | Gone: 0929476d3 |
| M1 `build_bind_attribute` | Still 226 in Mastodon (d) |
| `Vary: Sec-Fetch-Site` | Still in Mastodon (b); rails/rails 59500 open |
| `precision: nil` timestamps | Still in Mastodon, rubygems.org and Chatwoot (CW3) (b) |
| Enum error lists the valid values | Still 1 in Mastodon (b) |
| CW1 empty `where` | Gone: rails/rails 59642 |
| CW2 `Resolver#_find_all` | Still over 140 in Chatwoot (d); rails/rails 59644 was closed |
| CW4, CW5 | Still 2 and 2 in Chatwoot (b) |
| F1 (Forem) | Repro passes; Forem: FOREMF1 |
| DS1 (Discourse) | DS1STATE |
| DS2 | Gone: rails/rails 59595 |
| OP1, OP8 (OpenProject) | Merged as rails/rails 59661 and 59662; the suite was not rerun |
| Positional `Arel::Table.new` | Only warns: rails/rails 59574 |

## Not run

NOTRUN
