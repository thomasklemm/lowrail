# Rails-main boot check 2026-11-30

Rails main [`a5ced06d56`](https://github.com/rails/rails/commit/a5ced06d56bd36b1d8e5b222df9d9a0744fd4f9c) against v8.1.4.1 [`3f290b759c`](https://github.com/rails/rails/commit/3f290b759c8e2ffe7c257951b1255740751355e4), ruby 4.0.9, 21 census apps, 5 minutes. Previous run: 2026-11-27 (main [`088fc0cf61`](https://github.com/rails/rails/commit/088fc0cf61e4ba0c7987decafacc69adb3e22eec)). Made by `script/rails-main-boot` ([how it works](rails-main-boot.md)); raw data in [`bench/upstream/rails-main-boot/2026-11-30/`](../../bench/upstream/rails-main-boot/2026-11-30/).

## New breaks

None.

Breaks already in the previous run: none.
Fixed since the previous run: none.

## Per app

| App | bundle | boot | eager_load | runner | Notes |
|---|---|---|---|---|---|
| blog | ok | ok | ok | ok |  |
| campfire | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 boot: `RuntimeError: Unknown version "8.2"` |
| casa | ok | ok | ok | ok |  |
| chatwoot | ok | ok | ok | ok |  |
| codetriage | ok | ok | ok | ok |  |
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
