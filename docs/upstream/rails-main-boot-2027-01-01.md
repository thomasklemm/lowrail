# Rails-main boot check 2027-01-01

Rails main [`789de24219`](https://github.com/rails/rails/commit/789de24219c651d2d425fbf6b7985708c5047858) against v8.1.4.1 [`3f290b759c`](https://github.com/rails/rails/commit/3f290b759c8e2ffe7c257951b1255740751355e4), ruby 4.1.0; ruby 4.0.10 for chatwoot, codetriage, flow, 22 census apps, 3 minutes. Previous run: 2026-12-28 (main [`ab36d60247`](https://github.com/rails/rails/commit/ab36d60247ec45695038a109b860b2f009adcf7d)) for chatwoot, codetriage, flow; none for the others. Made by `script/rails-main-boot` ([how it works](rails-main-boot.md)); raw data in [`bench/upstream/rails-main-boot/2027-01-01/`](../../bench/upstream/rails-main-boot/2027-01-01/).

## New breaks

None.

Breaks already in the previous run: chatwoot (boot), codetriage (boot).
Fixed since the previous run: none.

## Per app

| App | Ruby | bundle | boot | eager_load | runner | Notes |
|---|---|---|---|---|---|---|
| blog | 4.1.0 | ok | ok | ok | ok |  |
| campfire | 4.1.0 | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 boot: `RuntimeError: Unknown version "8.2"` |
| casa | 4.1.0 | ok | ok | ok | ok |  |
| chatwoot | 4.0.10 | ok | break | not reached on main | not reached on main | main boot: `Bundler::GemRequireError: There was an error while trying to load the gem 'omniauth-rails_csrf_protection'.` |
| codetriage | 4.0.10 | ok | break | not reached on main | not reached on main | main boot: `NoMethodError: undefined method 'to_time_preserves_timezone=' for module ActiveSupport` |
| discourse | 4.1.0 | ok | ok | ok | ok |  |
| docuseal | 4.1.0 | ok | ok | ok | ok |  |
| fizzy | 4.1.0 | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 boot: `NameError: undefined method 'call' for class 'Hash'` |
| fizzy-mysql | 4.1.0 | ok | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | db setup failed: fizzy-mysql: db:create failed; 8.1 boot: `NameError: undefined method 'call' for class 'Hash'` |
| flow | 4.0.10 | fails on 8.1 only | not reached on 8.1, main ok | not reached on 8.1, main ok | not reached on 8.1, main ok | 8.1 bundle: `Bundler: Could not find compatible versions \| Because every version of rails depends on activestorage = 8.1.4.1 \|   and every version of activestorage depends` |
| hackatime | 4.1.0 | ok | ok | ok | ok |  |
| lago | 4.1.0 | ok | ok | ok | ok |  |
| lobsters | 4.1.0 | ok | ok | ok | ok |  |
| loomio | 4.1.0 | ok | ok | ok | ok |  |
| mastodon | 4.1.0 | ok | ok | ok | ok |  |
| pingcrm | 4.1.0 | ok | ok | ok | ok |  |
| react-starter-kit | 4.1.0 | ok | ok | ok | ok |  |
| redprints-cfp | 4.1.0 | ok | ok | ok | ok |  |
| rubygems | 4.1.0 | ok | ok | ok | ok |  |
| sure | 4.1.0 | ok | ok | ok | ok |  |
| thinkroom | 4.1.0 | ok | ok | ok | ok |  |
| writebook | 4.1.0 | ok | ok | ok | ok |  |

## Against Ruby 4.0.10 on the same commits

This is the first run with each app on its own Ruby. To separate a Ruby change from a Rails change, every app ran
once more on 4.0.10 against the same two Rails commits
([rails-main-boot-2027-01-01-ruby-4.0.10.md](rails-main-boot-2027-01-01-ruby-4.0.10.md)). All 22 apps give the same
result on both Rubies, with the same check states, error classes and messages, so nothing here comes from Ruby, a gem
or Rails. The 19 apps now on 4.1.0 pass every check on it, except Campfire, Fizzy and fizzy-mysql, which target 8.2
and fail only on 8.1, as on 4.0.10. On 4.1.0, nine of them (Writebook, Thinkroom, Lago, Sure, Loomio, Discourse,
Mastodon, Lobsters, Docuseal) bundle with the frontier-master overlay in `.corpus/boot-frontier-APP`. CodeTriage,
Chatwoot and Flow stay on 4.0.10 and keep their series. The CodeTriage and Chatwoot boot breaks are the 8.2 removals
of Active Support APIs deprecated in 8.1, as recorded since 2026-12-21.

Runtime on 2 vCPUs and 4 GB: this record's warm run took 3 minutes. The first 4.1.0 bundle on that orb took 56 minutes, most
of it compiling grpc for Loomio from source, with `GRPC_RUBY_BUILD_PROCS=1`. Parallel grpc compiles ran the orb out
of memory.
