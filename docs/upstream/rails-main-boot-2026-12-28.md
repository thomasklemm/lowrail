# Rails-main boot check 2026-12-28

Rails main [`ab36d60247`](https://github.com/rails/rails/commit/ab36d60247ec45695038a109b860b2f009adcf7d) against v8.1.4.1 [`3f290b759c`](https://github.com/rails/rails/commit/3f290b759c8e2ffe7c257951b1255740751355e4), ruby 4.0.10, 22 census apps, 9 minutes. Previous run: 2026-12-21-ruby-4.0.10 (main [`4f118f79db`](https://github.com/rails/rails/commit/4f118f79db9dd935c3bb722abc7a4356b4591e85)). Made by `script/rails-main-boot` ([how it works](rails-main-boot.md)); raw data in [`bench/upstream/rails-main-boot/2026-12-28/`](../../bench/upstream/rails-main-boot/2026-12-28/).

## New breaks

None.

Breaks already in the previous run: chatwoot (boot), codetriage (boot).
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
| rubygems | ok | ok | ok | ok |  |
| sure | ok | ok | ok | ok |  |
| thinkroom | ok | ok | ok | ok |  |
| writebook | ok | ok | ok | ok |  |
