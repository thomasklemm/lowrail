# Rails-main boot check 2026-12-21

Rails main [`4f118f79db`](https://github.com/rails/rails/commit/4f118f79db9dd935c3bb722abc7a4356b4591e85) against v8.1.4.1 [`3f290b759c`](https://github.com/rails/rails/commit/3f290b759c8e2ffe7c257951b1255740751355e4), ruby 4.0.9, 21 census apps, 9 minutes. Previous run: 2026-12-14 (main [`184207cb8e`](https://github.com/rails/rails/commit/184207cb8e2dbe15ab7d3956d536e873c0b148cd)). Made by `script/rails-main-boot` ([how it works](rails-main-boot.md)); raw data in [`bench/upstream/rails-main-boot/2026-12-21/`](../../bench/upstream/rails-main-boot/2026-12-21/).

## New breaks

| # | Check | Error | Apps | First app frame | Range | Introduced by | Ownership (search hits) |
|---:|---|---|---|---|---|---|---|
| 1 | boot | `NoMethodError \| undefined method 'to_time_preserves_timezone=' for module ActiveSupport` | codetriage | `config/initializers/new_framework_defaults.rb:18:in '<main>'` | [`184207cb8e`](https://github.com/rails/rails/commit/184207cb8e2dbe15ab7d3956d536e873c0b148cd)…[`4f118f79db`](https://github.com/rails/rails/commit/4f118f79db9dd935c3bb722abc7a4356b4591e85) | [#60571](https://github.com/rails/rails/pull/60571) [`71e0f47214`](https://github.com/rails/rails/commit/71e0f47214add0ad7c4f383301936f5b4d54d1c3) (found) | upgrade guide on main mentions to_time_preserves_timezone; rails/rails#58596 (PR, open, AxelTheGerman): Fix integration session engine script name [Engine]; rails/rails#59152 (issue, open, mhenrixon): Engine routes added with `routes.append`/`routes.prepend` keep the app from being ractorized [Engine]; rails/rails#57411 (PR, open, brunodccarvalho): Support engine routes in rails routes --unused [Engine]; rails/rails#59525 (PR, open, drymar): Make routes added with append and prepend shareable across Ractors [Engine]; rails/rails#12940 (issue, open, ReneB): Railties::Engine.isolate_namespace leaks host application's url_helpers into action_methods for that engine's controllers. [Engine] |
| 2 | boot | `Bundler::GemRequireError \| There was an error while trying to load the gem 'omniauth-rails_csrf_protection'.` | chatwoot | `config/application.rb:9:in '<top (required)>'` | [`184207cb8e`](https://github.com/rails/rails/commit/184207cb8e2dbe15ab7d3956d536e873c0b148cd)…[`4f118f79db`](https://github.com/rails/rails/commit/4f118f79db9dd935c3bb722abc7a4356b4591e85) | [#60571](https://github.com/rails/rails/pull/60571) [`71e0f47214`](https://github.com/rails/rails/commit/71e0f47214add0ad7c4f383301936f5b4d54d1c3) (found) | upgrade guide on main mentions active_support; rails/rails#59146 (issue, open, markokajzer): `config.active_support` settings in `config/initializers` are silently ignored [rails_csrf_protection]; rails/rails#54363 (PR, open, seanpdoyle): Add `active_support/core_ext/symbol/inflections` [active_support]; rails/rails#60706 (PR, open, sampokuokkanen): Use SimpleDelegator for InspectionMask [active_support]; rails/rails#56383 (PR, open, marian13): Stdlib `blank` core extensions are not loaded for standalone `activemodel` [active_support]; rails/rails#60764 (PR, open, DaniG2k): Index multi-parameter attribute keys once in `ActionController::Parameters#permit` [active_support] |

Breaks already in the previous run: none.
Fixed since the previous run: none.

## Per app

| App | bundle | boot | eager_load | runner | Notes |
|---|---|---|---|---|---|
| blog | ok | ok | ok | ok |  |
| campfire | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 boot: `RuntimeError: Unknown version "8.2"` |
| casa | ok | ok | ok | ok |  |
| chatwoot | ok | break | not reached on main | not reached on main | main boot: `Bundler::GemRequireError: There was an error while trying to load the gem 'omniauth-rails_csrf_protection'.` |
| codetriage | ok | break | not reached on main | not reached on main | main boot: `NoMethodError: undefined method 'to_time_preserves_timezone=' for module ActiveSupport` |
| discourse | ok | ok | ok | ok |  |
| docuseal | ok | ok | fails on both | skipped | 8.1 eager_load: `RuntimeError: Could not load libpdfium library. Make sure it's installed and in your library path. Error: Could not open library 'libpdfium.so': libpdfium.so: c`; main eager_load: `RuntimeError: Could not load libpdfium library. Make sure it's installed and in your library path. Error: Could not open library 'libpdfium.so': libpdfium.so: c` |
| fizzy | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 boot: `NameError: undefined method 'call' for class 'Hash'` |
| fizzy-mysql | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | db setup failed: fizzy-mysql: db:create failed; 8.1 boot: `NameError: undefined method 'call' for class 'Hash'` |
| flow | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 bundle: `Bundler: Could not find compatible versions \| Because every version of rails depends on activestorage = 8.1.4.1 \|   and every version of activestorage depends` |
| hackatime | ok | ok | ok | ok |  |
| lago | ok | ok | ok | ok |  |
| lobsters | ok | ok | ok | ok |  |
| loomio | ok | ok | ok | ok |  |
| mastodon | ok | ok | ok | ok |  |
| pingcrm | ok | ok | ok | ok |  |
| react-starter-kit | ok | ok | ok | ok |  |
| redprints-cfp | ok | ok | ok | ok |  |
| sure | ok | ok | ok | ok |  |
| thinkroom | ok | ok | ok | ok |  |
| writebook | ok | ok | ok | ok |  |

## Ranking and ownership (checked by hand)

Two new breaks, both from one merge: #60571 ("Remove deprecated Active Support code for Rails 8.2", merged
2026-12-14, [`71e0f47214`](https://github.com/rails/rails/commit/71e0f47214add0ad7c4f383301936f5b4d54d1c3)). It removes
two APIs that v8.1.4.1 already deprecates with "will be removed in Rails 8.2" warnings, and the 8.2 release notes on
main list both removals. Neither is a Rails regression, so no pr-queue item. The script's search hits in the table
above match on "Engine" and "active_support" and are unrelated.

**1. Chatwoot: `omniauth-rails_csrf_protection` 1.0.2 requires `active_support/configurable`.** Severity: the app
does not boot. Reach: Chatwoot, the only census lockfile with omniauth-rails_csrf_protection 1.x; the gem is a
common OmniAuth companion, so apps outside the census that stay on 1.x break the same way. Ownership: the gem fixed it
in 2.0.0 (2025-11-23, cookpad/omniauth-rails_csrf_protection#25; 2.0.1 is current). Chatwoot's Gemfile pins
`'~> 1.0', '>= 1.0.2'`, so its 8.2 upgrade needs the 2.x bump. Nothing for Rails to do.

**2. codetriage: `ActiveSupport.to_time_preserves_timezone = true` in `config/initializers/new_framework_defaults.rb`.**
Severity: the app does not boot (NoMethodError). Reach: codetriage only; it is a leftover Rails 5 defaults file.
writebook sets the config form `config.active_support.to_time_preserves_timezone = :zone` and still boots, because
`active_support.set_configs` skips keys without a setter, so the config form is now silently ignored (`:zone` is the
8.0+ behavior anyway). Ownership: covered by the 8.1 deprecation warning and the 8.2 release notes; codetriage's
fix is deleting the line. Side note: the upgrade guide's old "Preserve Timezone of the Receiver" section (Ruby 2.4,
Rails 5.0 upgrade) still shows `ActiveSupport.to_time_preserves_timezone = false`, which now raises. Recorded as a
lead only.
