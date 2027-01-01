# Ecosystem round 3: gem suites on Rails main before 8.2 (2026-12-31)

Third round of the gem-suite comparison, after [round 1](ecosystem-tests.md) and [round 2](ecosystem-round-2.md). It runs
the gems of both rounds again and adds the most downloaded gems that hook into Rails, ranked by downloads and by the
lockfiles of the census apps. A failure counts only if it fails in both runs on main and passes in both runs on
8-1-stable.

**Result:** 246 suites from 199 gem repositories (49 from the earlier rounds, 150 new), about
102,000 tests per run. 197 of the repositories ran: 43 have failures that are new on main, 154 have none. Two did not run.
Five Rails regressions came out of it: one is ready to open (AJK2), one was fixed by another PR that is now merged (RBK1), and three
have a fix from someone else (INF1, UCR1, ESC1). Five gems have a patch here that waits for a fork: draper, active_hash,
logstasher, activerecord-typedstore and rspec-activemodel-mocks. The other failures are deliberate Rails changes that the gems have to follow, or
tests that need a change.

## Setup

| | |
| --- | --- |
| Rails 8-1-stable | `ee7a604794` (8.1.4.1) |
| Rails main | `903bb50d2a` |
| Ruby | 4.1.0 |
| Manifest | [round-ecosystem-3.yml](../../bench/upstream/readiness/round-ecosystem-3.yml), 246 suites |
| Lock difference | what Rails main itself changes: herb, marcel 2, psych, ractor-dispatch, stringio and globalid added or bumped, connection_pool dropped or, in one suite, lowered |
| Databases | SQLite, PostgreSQL 15, MariaDB 11.8 (mysql2 and trilogy), Redis |
| Seeds | 4242 and 1717 |
| Every suite and flag | [summary.md](../../bench/upstream/readiness/round-ecosystem-3/summary.md), [flags.tsv](../../bench/upstream/readiness/round-ecosystem-3/flags.tsv) |
| Raw runs | [903bb50d2a.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/164ea14b8d6c7434d96c209da26c429a890ef8a7/bench/upstream/readiness/round-ecosystem-3/903bb50d2a.tar.xz): results per run and both locks of every suite |

Many suites needed setup edits for Ruby 4.1 or for removed settings. They are the same on both branches and are listed as
`shims` and `bumps` in the manifest.

## Regressions in Rails

| ID | What breaks | Found by | Cause | State |
| --- | --- | --- | --- | --- |
| AJK2 | `ActiveJob::Arguments.serialize` turns keyword arguments collected with `ruby2_keywords` into a positional Hash; ViewComponent's `render_later` with keyword arguments usually raises in the job | view_component | rails/rails 60468 | fork branch `ajk2-serialize-flagged-keywords`, two approvals |
| RBK1 | After a rollback, a record with a single timestamp primary key has the seconds as its id; the next save writes that key on SQLite and raises on PostgreSQL | active_type | rails/rails 57638 | fork branch `rbk1-time-primary-key-rollback`, superseded by rails/rails 61249, merged 2027-01-01, which rewrote the same method |
| UCR1 | On PostgreSQL, `remove_unique_constraint :table, :column` raises `ArgumentError` when the constraint has a custom name or was made from an index. A rollback written that way fails. A bulk `change_table` with `using_index:` still drops an unrelated constraint | strong_migrations (2 failures on PostgreSQL), online_migrations (1) | rails/rails 60193, `28309bc919` | not built: wtn has the same fix with tests open on his own fork (wtn/rails 23, `26f8fe242c`, since 2026-12-15), but not in rails/rails. strong_migrations passes with it ([probe](../../bench/upstream/ucr1)) |
| INF1 | Booting a second Rails application in one process raises `FrozenError`, because Rails freezes the inflections after each boot and the second freeze changes a frozen object | sentry-rails (817 examples: 14 and 4 failures on 8-1-stable, 762 and 709 on main, 42 on main with the fix in one seed) | rails/rails 57922 | fixed by someone else: rails/rails 61310, merged 2026-12-31 ([probe](../../bench/upstream/inf1)) |
| ESC1 | `establish_connection` with an equal hash or URL keeps the old pool, so a dropped or replaced database stays connected and an in-memory one keeps its tables | rails_event_store (162 failures), database_cleaner-active_record (14), active_hash (1) | rails/rails 58306 | already reported as 59028, with 59029 and 59135 open; not built here |

The ESC1 counts come from runs with a local fix: rails_event_store and database_cleaner-active_record then have no failure,
and active_hash keeps only its two test-only ones.

Of the 42 sentry-rails failures left with INF1, 31 don't fail on 8-1-stable. Ten are in
its Action Cable spec, where most raise the rspec-rails 8.1.2 error below. The others are mainly tracing and Active Job specs. The open
sentry-ruby 2972 (Action Cable) and 3241 (database spans) probably cover part of them; we did not trace each one.

On the fork, only the rails-new-docker and devcontainer checks run. The framework suites named in the queue items ran
locally.

One new 8.2 feature has a gap: on MariaDB, a rolled-back `add_reference ..., algorithm: :instant` raises, because the
option is also applied to dropping the column and its index, which MariaDB can't do instantly. strong_migrations shows it with mysql2
and trilogy (2 failures each, 6 more depend on the order and look like leftovers of the first). The option doesn't exist in 8.1, so this is not a
regression. We did not try MySQL itself and built nothing.

## Deliberate changes that gems have to follow

| Gem (downloads) | What an app sees on main | Cause | State |
| --- | --- | --- | --- |
| draper (65.8M) | A job or `deliver_later` mail that gets a decorator raises `DeserializationError`. With `delegate_all` it gets the undecorated record instead, without an error | rails/rails 57742: Active Job locates records with `where`. 59941, which kept `find`-only classes working, was closed | DPR1, patch [g3](../../bench/upstream/ecosystem/patches/g3-draper-decorators-in-jobs.patch), opened as [draper 969](https://github.com/drapergem/draper/pull/969) |
| logstasher (7.5M) | An app with logstasher doesn't boot: `attach_to` is gone from the Action View and Active Job log subscribers | rails/rails 55900 | LST1, patch [g4](../../bench/upstream/ecosystem/patches/g4-logstasher-rails-8-2.patch), two approvals; no fix or report found in the gem |
| rspec-rails (433.9M) | With the released 8.1.2, every channel spec that calls `stub_connection` or `subscribe` fails with "Described class is not a connection class" ([probe](../../bench/upstream/ecosystem/rspec-rails-channel)) | Rails' new Action Cable test classes, 879c139d57 and 09f6734247 | fixed on the gem's main (29cad6c9) for its 8.2.0, not released. A typo left there (`capitialize`) turns its wrong-class message into a `NoMethodError` |
| rspec-activemodel-mocks (27.1M) | `mock_model("Name")` for a class that doesn't exist raises `NoMethodError: schema_context` when it is assigned to a `belongs_to`. `where` with a mock of a real model raises too, for `read_attr` | rails/rails 59120 and 1a1dd2bc45 | RMM1, patch [g6](../../bench/upstream/ecosystem/patches/g6-mock-model-associations.patch), two approvals ([probe](../../bench/upstream/ecosystem/mock-model)) |
| any app with its own GlobalID locator that has only `locate`, found in que's specs (5.2M) | A job with such a record as argument raises `DeserializationError`: Active Job now needs `locate_many` | rails/rails 57742; the globalid 1.5.0 docs say so, and rails/rails 59941 kept it that way | each app: inherit from `GlobalID::Locator::BaseLocator` |
| activerecord-typedstore (4.5M) | On the gem's main, `public?` and other generated store methods raise `NoMethodError` after `reset_column_information` (34 failures). The released 1.6.0 doesn't work on main at all (450 failures) | our own rails/rails 61271; 1.6.0 defines attribute methods for its stores, which main rejects since rails/rails 59141 | ATS1, patch [g5](../../bench/upstream/ecosystem/patches/g5-typedstore-attribute-methods-after-reset.patch) for the gem's main, opened as [activerecord-typedstore 116](https://github.com/byroot/activerecord-typedstore/pull/116) ([probe](../../bench/upstream/ecosystem/typedstore-reset)) |
| active_record_query_trace (37.3M) | The gem doesn't load: its log subscriber calls `attach_to` | rails/rails 55900 | known since the [app suites](app-suites.md); nothing open in the gem |
| active_hash (21.5M) | Assigning an ActiveHash record to a polymorphic `belongs_to`, or passing one to `where`, raises `NoMethodError: schema_context` | rails/rails 59120 | AHH1, patch [g2](../../bench/upstream/ecosystem/patches/g2-active-hash-polymorphic-belongs-to.patch), opened as [active_hash 353](https://github.com/active-hash/active_hash/pull/353) |
| caxlsx (59M) | Rails 8.2 can't be installed: 4.5.0 needs marcel 1, Active Storage 8.2 needs marcel 2 | rails/rails 58549 | caxlsx 542 merged, not released |
| acts_as_paranoid (14.6M) | The gem doesn't load: it pushes to the frozen `ActiveRecord::Callbacks::CALLBACKS` | 9d62cf33de | gem PR 398 open, removes the push |
| statesman (7.6M) | The private reflection method `join_keys` is gone: 116 failures on SQLite, 119 on PostgreSQL | rails/rails 59120 | gem PR 585 open |
| mobility (9.2M) | Queries on translated attributes ask for a column that doesn't exist: 90 failures on SQLite, 90 on MySQL, 188 on PostgreSQL | c8490688d7 | gem issue 692 and PR 693 open |
| active_type (4.7M) | 101 failures, 91 left with RBK1: the dummy connection has no `reconnect`, which a commit can now call (939838b503); records used for a cast raise on read (46289b7326); marshalling format 6.1 is gone (4d8842eb3f) | several | gem side, nothing open |
| active_record-acts_as (1.8M) | `actable` raises: it uses the undocumented return value of `belongs_to` | rails/rails 59462 | gem side, nothing open |
| ancestry (41.8M) | `validation_context=` is gone | rails/rails 58220 | as in round 2, reported in the gem |
| haml-rails (62.0M) | The scaffold form uses `form.button` | rails/rails 48711 | gem side, template only |
| js-routes (19.5M) | `to_query` drops empty arrays nested in arrays | 2750d65efd | gem side, edge case |
| scenic (48.9M) | With 1.9.0, migrations that change views raise `wrong number of arguments` (19 failures) | as in round 2, R2-2 | 2.0.0.rc1 fixes it; two specs there still need an explicit order |
| store_model (7.4M) | 13 failures | as in round 2, R2-10 and R2-11 | gem side |
| online_migrations (1.8M) | 5 deprecations of `Arel::Table.new` with a positional name | deprecated for 8.3 | fixed on the gem's main |
| activerecord-postgis-adapter (29.0M) | 11.1.1 allows only Active Record 8.1. With that limit lifted, the first schema read raises `ArgumentError`: the gem overrides the private `new_column_from_field`, which has a new argument | rails/rails 59141 | gem PR 445 for Rails 8.2 open; we did not run it |
| apps and test apps with `show_exceptions = false`, such as attr_json's and combustion's | They no longer boot. Rails 7.2 dropped the value but kept booting; `:all`, `:rescuable` and `:none` work | the 8.2 CHANGELOG lists it | each app or gem |

## Test-only

The gem works on main in these; only its tests need a change.

- **activeadmin:** 339 of 342 failures come from a spec helper that calls the private
  `LookupContext::DetailsKey.view_context_class`, moved in 397b83cbf8. Two more are the same error inside an
  expectation, and one is the deprecation of `Mime::EXTENSION_LOOKUP`.
- **rails-controller-testing, breadcrumbs_on_rails, active_model_serializers:** test routes use a dynamic `:controller`,
  removed in 92d809905b. With explicit routes, rails-controller-testing gives the same results on both branches.
- **bootstrap_form:** its isolated view tests don't load Action Text's helpers (43c4495953). Pages of its demo app
  render the wrapped rich text field on both branches, with and without eager loading.
- **cloudflare-rails:** Rails now answers a request that fails the IP spoofing check with 400 instead of raising through
  the stack. `remote_ip` gives the same answers on both branches in a probe of 13 header combinations.
- **omniauth-rails_csrf_protection, doorkeeper, clearance:** the 8.2 defaults check the `Sec-Fetch-Site` header instead
  of a token (88b5c78d38). omniauth still rejects both bad requests, with `InvalidCrossOriginRequest`. doorkeeper's forged
  request is accepted because it has no such header and uses plain HTTP, which Rails allows on purpose. doorkeeper and
  clearance pass with `load_defaults 8.1`.
- **globalid:** the test builds a second application; message verifiers now use the key of `Rails.application`
  (f0b57bed65). An app's own key and signatures are the same as on 8.1.
- **draper:** one spec stubs a frozen constant.
- **inertia-rails:** two specs run only where `escape_json_responses?` exists.
- **minitest-rails**, seen through devise_token_auth: it expects Action Mailer to load Active Job, which rails/rails 60013 stopped. This was our own change.
- **rspec-rails:** five more specs use a GlobalID test double without `where` (rails/rails 57742); fixed on its main.
- **shrine:** it stubs `@columns_hash`.
- **administrate, wicked, will_paginate:** they write to the frozen `default_url_options` (rails/rails 58483). will_paginate
  also counts schema queries ([R2-18](ecosystem-round-2.md)).
- **mission_control-jobs, solid_cache, solid_cable:** their Rakefiles load `rails/tasks/statistics.rake`, removed in 8.2 after a
  deprecation; solid_cable's and solid_cache's mains no longer do. solid_cache has three more that round 2 explained (R2-16, R2-17), with
  gem PR 329 open. mission_control-jobs has three more: `retry_on` now keeps fractions of a second (ee98d9c320), and a deferred
  enqueue restores a locale that is no longer available (699751bf11). Both causes come from reading the code.
- **shoulda-matchers:** 80 failures from one spec helper that passes a positional Hash to `get`, removed after a deprecation
  (87f3e47cdd), and two from R2-15. One acceptance failure is still R2-1 of [round 2](ecosystem-round-2.md), a narrow Rails
  behaviour change for tables without a primary key.
- **discard (37.0M):** main also restores a record after a savepoint rollback, probably 5d4b65a752.
- **rails_admin:** a `load_schema` override that main ignores (rails/rails 58437), and `complete!` without `run!`
  (0d96e7f62b).
- **kredis:** the removed `colorize_logging=`, and two tests that depend on when `BigDecimal#to_s` is loaded (cause guessed).
- **rails_semantic_logger:** the removed `raise_on_open_redirects`.
- **carrierwave, lockbox, kredis:** they load `active_support/core_ext/class/attribute` before `active_support`, which main no longer
  allows (WSR1). The suites ran with `active_support` loaded first.
- **groupdate, pghero, test-prof, kt-paperclip, sorcery, active_storage_validations:** only flaky tests, or tests that already fail on 8-1-stable.

## No new failures

From the earlier rounds (36): activerecord-import, acts-as-taggable-on, acts_as_list, acts_as_tenant, administrate, audited, bullet, cancancan, carrierwave, closure_tree, counter_culture, delayed_job_active_record, devise, factory_bot_rails, friendly_id, good_job, groupdate, importmap-rails, jbuilder, kaminari, lograge, money-rails, pagy, paper_trail, paranoia, pg_search, propshaft, pundit, rails-controller-testing, ransack, responders, sidekiq, simple_form, solid_cable, solid_queue, turbo-rails.

New in this round (116): action_policy, actionpack-action_caching, actionpack-page_caching, active_link_to, active_model_otp, active_record_doctor, active_record_union, active_storage_validations, activemodel-serializers-xml, activerecord-session_store, activerecord_json_validator, activeresource, acts_as_votable, after_commit_everywhere, ahoy, alba, amoeba, annotaterb, apartment, ar_lazy_preload, attr_encrypted, attr_json, authlogic, authtrail, awesome_nested_set, aws-activejob-sqs-ruby, aws-sdk-rails, better-html, blazer, blind_index, breadcrumbs_on_rails, caxlsx_rails, client_side_validations, console1984, cucumber-rails, dalli, data-migrate, database_consistency, deep_cloneable, deprecation_toolkit, devise-jwt, devise-two-factor, devise_invitable, devise_token_auth, doorkeeper-openid_connect, email-spec, enumerize, exception_notification, flipper, formtastic, frozen_record, fx, globalize, goldiloader, gon, graphql-ruby, hair_trigger, haml, has_scope, hashid-rails, i18n-active_record, inertia-rails, inherited_resources, inline_svg, invisible_captcha, job-iteration, jsonapi-serializer, kt-paperclip, letter_opener, letter_opener_web, lockbox, logidze, lookbook, maintenance_tasks, meta-tags, neighbor, nilify_blanks, noticed, panko_serializer, pay, pghero, postgresql_cursor, premailer-rails, pretender, prosopite, public_activity, rack-mini-profiler, rails-dom-testing, rails-settings, rails-settings-cached, rails_autolink, ranked-model, recaptcha, redis-actionpack, reform-rails, roadie-rails, rolify, rollup, route_translator, rswag, seed-fu, shakapacker, slim-rails, sorcery, sprockets-rails, state_machines-activemodel, state_machines-activerecord, strip_attributes, test-prof, valid_email2, validates_timeliness, vite_ruby, web-console, wicked_pdf, with_advisory_lock, with_model.

Some of these needed setup edits, and some fail the same tests on both branches; `summary.md` has the counts.

For que only the Active Job and Active Record specs ran, because the full suite hung on 8-1-stable here. For
activerecord-postgis-adapter only its own tests ran, not the Active Record suite.

rabl (593 tests) and phlex-rails (104) print totals the runner can't read; we compared them by hand and they are equal.

## Not run

| Gem | Why |
| --- | --- |
| identity_cache | its memcached gem doesn't compile here |
| anycable-rails | compiling grpc needs more than the 8 GB of the machine |

sentry-rails has two full runs per branch, but we stopped the runner's extra single-test runs, which would have repeated about 700
failures. It is therefore missing in `summary.md`; its runs are in the raw archive.

## What needs Thomas

Decided on 2026-12-31: ATS1, DPR1 and AHH1 are open, AJK2 opens when a Rails slot is free (INF1 was fixed by someone else the same day), and the patches for logstasher and rspec-activemodel-mocks stay here.

- RBK1: nothing, rails/rails 61249 fixed it on 2027-01-01.
- UCR1: whether to ask wtn to open his fix in rails/rails before 8.2.
- Whether to report the `capitialize` typo on rspec-rails' main.
