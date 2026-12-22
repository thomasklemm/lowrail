# Ruby 4.1.0 switch: pins, dry run and release-day steps

Ruby 4.1.0 is due on 2026-12-25 (4.1.0-preview2 was tagged on 2026-12-08, no RC). On release day the routine
census cell, CI's lowrail-profile matrix and the Ruby differential gain 4.1.0. The paused engine stays on 4.0.7. A
dry run on preview2 passed in the interpreter, YJIT and ZJIT. It turned up four traps, fixed or written into the
steps below: census variants, a census `--aa` bug, a mise build without ZJIT, and builds that can share one
`RUBY_DESCRIPTION`.

This page lists every Ruby pin and what happens to it, the steps for release day, the dry run, what 4.1 breaks for the
gems and apps we measure, and which of our ruby/ruby PRs ship in 4.1.0. One Ruby pin per comparison stays the rule:
each Ruby gets its own labels and its own A/A.

## Every Ruby pin and what happens to it on release day

| Pin | Where | Now | Release day |
| --- | --- | --- | --- |
| Engine, sealed pilot, gate | `mise.toml`, `.agents/setup` (4.0.7), `script/gate`, `gate-gems`, `token-ruby`, `blog-test-certificate`, `rails82-setup-check.rb`, `rails-drift`, `rails-main-census`, the 4.0.7 checks in `gem/lib` (sealed, render units, form scaffold), CI `test` job, `release-profile.yml`, [testing.md](../development/testing.md) | 4.0.7 | **stays** (paused engine) |
| lowrail-profile support matrix | CI `profile` job: 3.3, 3.4, 4.0 × Rails 7.2.4, 8.0.5.2, 8.1.4.1; macOS 3.3 and 4.0; advisory `head` | 3.3–4.0 | **gains 4.1** × the three Rails versions; the macOS newest row moves from 4.0 to 4.1 (Linux keeps 4.0); `head` stays advisory and becomes 4.2.0dev; [README-profile](../../gem/README-profile.md) lists 4.1 once the rows are green |
| lowrail-profile floor | `gem/lowrail-profile.gemspec` `>= 3.3` | 3.3 | stays |
| Census and Rails PR evidence | `Census::RUBY_PIN` (`script/census`, also the default of `cpu-census` and `framework-probe`, which now takes `--ruby`), `script/corpus` `LOWRAIL_CORPUS_RUBY`, `.agents/setup` | **4.0.10** since this change (DECISIONS has named it since 2026-11-27; the tools still said 4.0.9). Rounds already running on 4.0.9 pass `--ruby 4.0.9` | **gains a 4.1.0 row** on release day (fresh corpus, own A/A, against a 4.0.10 control on the same Rails commit). The pin moves to 4.1.0 once that baseline is committed: `RUBY_PIN`, `LOWRAIL_CORPUS_RUBY`, `.agents/setup` and the DECISIONS line together. Open bodies keep the Ruby they name |
| Weekly boot check | `rails-main-boot`'s own default `RailsMainBoot::RUBY` (its schedule passes no `--ruby`) | 4.0.10 since 2026-12-21 (restarted series; 4.0.9 before) | **stays** on 4.0.10 (Thomas, 2026-12-21): it looks for Rails regressions and compares main against 8.1 on one Ruby, so a 4.1-only break fails both trees and is not reported as a Rails break. 4.1 gets its own census baseline instead |
| Ruby differential | `ruby-differential weekly`: master tip and k0kubun's newest `zjit-headline*` | master, headline | **stays**, and **gains a `v4.1` series**: `weekly --commit v4.1.0 --name v4.1.0-SHA10` on release day, later 4.1.x patch releases compare with it |
| ZJIT micros of candidates | DECISIONS "master × ZJIT"; `script/upstream-bench` | pinned master | **stays** on master: ZJIT fixes land on master and reach 4.2 |
| 4.1 measurements | DECISIONS "4.1 is measured on pinned Ruby master" | master | the routine cell moves to 4.1.0 as above; master stays the frontier ([measurement-matrix](measurement-matrix.md)) |
| `rails-suite`, `min-versions` | `RUBY_VERSION` checks and the running Ruby | ≥ 3.4 | stay |

**Why 4.0.10 for the control:** DECISIONS has named 4.0.10 the evidence pin since 2026-11-27, and the release-day
comparison is new, so it starts there. The weekly boot check moved to 4.0.10 too and stays there.

## Release-day steps

The schedule checks for the `v4.1.0` tag and tarball. Then, on this orb (Rails' own test suites and the standalone
gem suites on 4.1 run in a separate compatibility thread, not here):

1. **One 4.1.0 build, with ZJIT.** mise's default `4.1.0` is a precompiled jdx/ruby build without ZJIT (so are its
   4.0.7, 4.0.9 and preview2). For a release both kinds print `ruby X.Y.Z (DATE revision SHA10) +PRISM`
   (precompiled 4.0.9 and source-built 4.0.10 here), and census `meta.json` compares only that string, so the two
   builds could mix unnoticed. Install the source build under the mise name, so
   that every tool's `4.1.0` is the same binary:
   `MISE_RUBY_COMPILE=1 RUBY_CONFIGURE_OPTS="--enable-yjit --enable-zjit --disable-install-doc" mise install ruby@4.1.0`.
   `.agents/setup` installs mise's precompiled builds; on a fresh orb `mise uninstall ruby@4.0.10` first, then build
   4.0.10 the same way for a ZJIT control.
2. **CI.** Once `ruby/setup-ruby` resolves `4.1`, apply [ci-4.1.patch](../../bench/upstream/ruby-4.1-switch/ci-4.1.patch) (`profile` job only: 4.1 × Rails 7.2.4 and 8.1.4.1, macOS newest row on 4.1).
3. **Census baseline.** A fresh corpus per Ruby on the same Rails main commit:
   `script/census setup --corpus census41 --rails SHA --ruby 4.1.0 [--ruby-overlays fixtures/corpus/frontier-master] --apps …`
   and `--corpus census4010 --ruby 4.0.10` without Ruby overlays; then
   `run --aa --modes interp,yjit,zjit` on each and `compare --base L2 --aa L …` across them. First try setup
   without the master overlays and record which apps install on 4.1.0 unchanged; overlays only where needed.
4. **Differential baseline.** `script/ruby-differential weekly --commit v4.1.0 --name v4.1.0-SHA10` (the census
   apps' own suites), then `compare --label 2026-12-25-v4.1.0-… --same-mode` twice: against the newest master label,
   and against the last 4.0.9 run, which 2026-11-27 split into `2026-11-27-vs409-v4.0.9-3e93b23afc` (blog,
   Campfire, CodeTriage, Fizzy, Hackatime, React starter kit, Redprints, Thinkroom, Writebook) and
   `2026-11-27-409-heavy-v4.0.9-3e93b23afc` (CASA, Discourse, Docuseal, Flow, Lago, Lobsters, Loomio, Mastodon,
   Sure). A difference against 4.0.9 counts only if `rerun` on 4.1.0 reproduces it alone.
5. **Bundler `---` recheck.** In an empty app with `.bundle/config` holding only `---`, run `bundle _4.0.23_ install`
   on 4.1.0 (it passed on preview2) and record the result in the breaks table.
6. **Records.** Raw data committed; this page, [measurement-matrix](measurement-matrix.md), [census](census.md) and
   the DECISIONS evidence lines updated.

## Fixes made before the release

* **Census variants for a newer release.** `script/census` gave a Ruby its own Gemfile variant only when it was a dev
  build (`RUBY_PATCHLEVEL < 0`). preview2 and master are dev builds, but 4.1.0 is not: it would have reused the
  4.0 lock, and a non-frozen `bundle install` would have rewritten that lock for both Rubies. Every Ruby other than
  stable 4.0 now gets its own variant; the 4.0 locks keep their unsuffixed names even after the pin moves.
  `ruby-differential` reuses `Census.ruby_suffix`, and `watch` prunes the variant of the Ruby it ran.
* **A release series in the differential.** Weekly labels `DATE-vX.Y.Z-SHA10` form the series `vX.Y`. Existing
  master and headline labels keep their series; malformed names such as `master.1` join no series.
* **One pin constant.** `cpu-census` and `framework-probe` default to `Census::RUBY_PIN` (4.0.10).

## Dry run on 4.1.0-preview2

Ruby `v4.1.0-preview2` (`30054fe83a`) built from source with YJIT and ZJIT by `script/ruby-differential build`;
Rails main `7fefa9d0c6`; a1.medium orb (4 cores). Allocation and instruction counts only, no wall-time claims. Raw
data: [dry-run-preview2](../../bench/upstream/ruby-4.1-switch/dry-run-preview2).

| Check | Interpreter | YJIT | ZJIT |
| --- | --- | --- | --- |
| lowrail-profile tests (CI's `profile` job), Rails 7.2.4 | 53 runs, 0 failures | same | same |
| lowrail-profile tests, Rails 8.0.5.2 | **3 failures** | 3 | 3 |
| lowrail-profile tests, Rails 8.1.4.1 | 53 runs, 0 failures | same | same |
| Census setup + `run --aa`, blog, Campfire, Writebook (`--ruby-overlays frontier-master`) | 27 workloads, A/A median ±0 | same | same |
| `upstream-bench` smoke (A/A on two paths to one build, objects and Callgrind with the pinned Valgrind, `--wall 2`) | runs, all inside A/A | JIT-flat in every window | JIT-flat in every window |
| `ruby-differential setup` + `run`, blog and Campfire (`zjit` and `zjit1`) | 655 tests | 0 differ | 0 differ |

* **lowrail-profile's three Rails 8.0 failures** are Active Support 8.0.5.2's json `quirks_mode` break (next
  section), not ours. The CI patch for release day leaves out the 4.1 × Rails 8.0.5.2 cell for that reason.
* **Census, preview2 against 4.0.9** on the same Rails commit: median −32 objects per request in the interpreter,
  −24 under YJIT; 23 of 27 workloads fall, 4 rise, no SQL changes. Both A/A pairs stay at median 0. This is a
  rehearsal of the release-day comparison, not a 4.1.0 result.
* **4.0.10 with ZJIT** installs as a mise source build (`MISE_RUBY_COMPILE=1`, 213 s) and ran blog in all three
  modes, so the release-day control works.
* **Fixed on the way:** `script/census run --aa` wrote `["ruby"]` instead of the Ruby description into the twin
  label's `meta.json`, because a local variable shadowed it, so a later run under that label would have been refused.
  No committed label has the bad value.
* **Release-day prerequisites:** the differential needs `rsync` and memcached (`script/ruby-differential services`
  installs them on a fresh orb); the census apps need Redis.

## What 4.1 breaks for the gems and apps we measure

Checked on preview2 and against current releases on 2026-12-21. Earlier sweeps:
[readiness](ruby-4.1-readiness.md), [ecosystem](ruby-4.1-ecosystem.md), [gems-on-master](gems-on-master.md).

| Break | Who it hits | State on 2026-12-21 |
| --- | --- | --- |
| Active Support 8.0.x passes `quirks_mode` to json; 4.1's default json 3.2.0 rejects it (`ArgumentError: unknown keyword: quirks_mode`) | apps on Rails 8.0; lowrail-profile's Rails 8.0.5.2 cell (3 failures in every mode) | fixed on `8-0-stable`, in no 8.0 release yet (8.0 is supported until 2027-01-31). The CI 4.1 row leaves Rails 8.0 out until a fixed release ships |
| Mocha ENV stubbing | apps whose tests stub `ENV` with Mocha | floehopper fixes it himself (freerange/mocha#809 stays open for him); Campfire (Mocha 3.1.0) and Sure lock Mocha, and Campfire's tests don't stub `ENV`. Nothing to post |
| `Pathname::SEPARATOR_PAT` and Bundler autoswitch to an old locked Bundler | apps locking Bundler ≤ 4.0.11 with path or git gems (Fizzy, Writebook upstream locks) | hsbt's topic. Nothing to post |
| Bundler 4.0.x and a `.bundle/config` that holds only `---` | apps that lock Bundler ≤ 4.0.23 | **does not reproduce on preview2:** `bundle _4.0.23_ install` with that file succeeds. Recheck on 4.1.0 |
| default net-http 0.10.0 needs net-protocol ≥ 0.3.0, so a lock with net-protocol 0.2.2 breaks every HTTP response | Fizzy and Writebook upstream locks | unchanged in preview2 (net-http 0.10.0, net-protocol 0.4.0 bundled). The census locks already have net-protocol 0.4.0 |
| cbor 0.5.x uses untyped data | Discourse, Flow, Loomio, Mastodon, Sure (webauthn → cose → cbor) | **fixed in a release:** cbor 0.6.2.2 builds and round-trips on preview2, and cose 1.4.0 requires it. The master overlays can drop the `nobu/cbor-ruby` git source for a cose bump |
| tiktoken_ruby 0.0.17 ships magnus 0.8.2 | Discourse | **fixed in a release:** 0.0.18 ships magnus 0.9.0 (not built here) |
| temporalio binaries cap Ruby `< 4.1.dev`; the source gem has no Rust sources | Flow | still capped in 1.13.0; Flow stays blocked until a 4.1 binary ships |
| commonmarker 0.23.x untyped data | Chatwoot | unchanged; the maintainer declined the 0.x port |
| prism became a bundled gem | Rails main without prism in the bundle | fixed in Rails (rails/rails#59611 merged 2026-11-26) |
| locked binary gems capped below 4.1.dev (ffi, nokogiri, sqlite3, pg, herb and others) | every app until the gems ship 4.1 binaries | the master overlays force source builds; release day records which apps install unchanged |
| ZJIT allocates more objects than the interpreter | Campfire +180, Writebook +60 to +90, Blog +3 to +8 objects per request on preview2 | known leads, not new: `URI.for(*split(uri), self)` into a rest parameter ([regression watch](ruby-4.1-regression-watch.md) #4) and interpolation (Shopify/ruby#1091) |

## Our ruby/ruby PRs in 4.1.0

See [inventory](inventory.md#ruby-41-which-of-our-rubyruby-prs-ship-in-410).
