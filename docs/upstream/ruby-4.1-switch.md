# Ruby 4.1.0 switch: pins, dry run and release-day steps

**Done.** Ruby 4.1.0 was released on 2026-12-25 and is the evidence pin since that day
([baseline](#release-410-baseline-2026-12-25)). CI's lowrail-profile matrix followed on 2026-12-26. The plan below was
written before the release and is kept as it was. The 4.0.7 pins stay. A dry run on preview2 passed in the interpreter, YJIT and ZJIT. It turned up four traps, fixed or written into the
steps below: census variants, a census `--aa` bug, a mise build without ZJIT, and builds that can share one
`RUBY_DESCRIPTION`.

This page lists every Ruby pin and what happens to it, the steps for release day, the dry run, what 4.1 breaks for the
gems and apps we measure, and which of our ruby/ruby PRs ship in 4.1.0. One Ruby pin per comparison stays the rule:
each Ruby gets its own labels and its own A/A.

## Every Ruby pin and what happens to it on release day

| Pin | Where | Now | Release day |
| --- | --- | --- | --- |
| 4.0.7 | `mise.toml`, `.agents/setup`, `rails-main-census`, `release-profile.yml` (the engine's 4.0.7 pins left main with it on 2026-12-21) | 4.0.7 | **stays** |
| lowrail-profile support matrix | CI `profile` job: 3.3, 3.4, 4.0 × Rails 7.2.4, 8.0.5.2, 8.1.4.1; macOS 3.3 and 4.0; advisory `head` | 3.3–4.0 | **gains 4.1** × Rails 7.2.4 and 8.1.4.1 (8.0.5.2 excluded for the Active Support quirks_mode failure); the macOS newest row moves from 4.0 to 4.1 (Linux keeps 4.0); `head` stays advisory and becomes 4.2.0dev; [README-profile](../../gem/README-profile.md) lists 4.1 once the rows are green |
| lowrail-profile floor | `gem/lowrail-profile.gemspec` `>= 3.3` | 3.3 | stays |
| Census and Rails PR evidence | `Census::RUBY_PIN` (`script/census`, also the default of `cpu-census` and `framework-probe`, which now takes `--ruby`), `script/corpus` `LOWRAIL_CORPUS_RUBY`, `.agents/setup` | **4.0.10** since this change (DECISIONS has named it since 2026-11-27; the tools still said 4.0.9). Rounds already running on 4.0.9 pass `--ruby 4.0.9` | **moved to 4.1.0** on 2026-12-25 (Thomas) after the release baseline: `RUBY_PIN`, `.agents/setup` and the DECISIONS line together, each installing the source build with YJIT and ZJIT through `script/install-ruby`. `LOWRAIL_CORPUS_RUBY` stays 4.0.10: `script/corpus` installs frozen 4.0 locks, which fail on 4.1.0 (blog and Campfire: nokogiri, sqlite3 and ffi binaries exclude 4.1, and Bundler may not re-resolve), while census gives 4.1.0 its own lock variant and passes its Ruby to `script/corpus`. Comparisons already running, apps that don't install on 4.1.0 ([census](census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)) and open bodies keep their Ruby |
| Weekly boot check | `rails-main-boot`'s own default `RailsMainBoot::RUBY` (its schedule passes no `--ruby`) | 4.0.10 since 2026-12-21 (restarted series; 4.0.9 before) | **moved to 4.1.0** per app (Thomas, 2027-01-01, replacing his 2026-12-21 decision to stay): every app that installs on 4.1.0 boots there, CodeTriage, Chatwoot and Flow stay on 4.0.10 (`RailsMainBoot::STAY`). Each app compares only with runs on its own Ruby, so the move is not reported as a Rails break ([rails-main-boot.md](rails-main-boot.md#schedule)) |
| Ruby differential | `ruby-differential weekly`: master tip and k0kubun's newest `zjit-headline*` | master, headline | **stays**, and **gains a `v4.1` series**: `weekly --commit v4.1.0 --name v4.1.0-SHA10` on release day, later 4.1.x patch releases compare with it |
| ZJIT micros of candidates | DECISIONS "master × ZJIT"; `script/upstream-bench` | pinned master | **stays** on master: ZJIT fixes land on master and reach 4.2 |
| 4.1 measurements | DECISIONS "4.1 is measured on pinned Ruby master" | master | the routine cell moves to 4.1.0 as above; master stays the frontier ([measurement-matrix](measurement-matrix.md)) |
| `min-versions` | `RUBY_VERSION` checks and the running Ruby | ≥ 3.4 | stays |

**Why 4.0.10 for the control:** DECISIONS has named 4.0.10 the evidence pin since 2026-11-27, and the release-day
comparison is new, so it starts there. The weekly boot check moved to 4.0.10 too, and to 4.1.0 per app on 2027-01-01.

## Release-day steps

The schedule checks for the `v4.1.0` tag and tarball. Then, on this orb (Rails' own test suites and the standalone
gem suites on 4.1 run in a separate compatibility thread, not here):

1. **One 4.1.0 build, with ZJIT.** mise's default `4.1.0` is a precompiled jdx/ruby build without ZJIT (so are its
   4.0.7, 4.0.9 and preview2). For a release both kinds print `ruby X.Y.Z (DATE revision SHA10) +PRISM`
   (precompiled 4.0.9 and source-built 4.0.10 here), and census `meta.json` compares only that string, so the two
   builds could mix unnoticed. `script/install-ruby 4.1.0` installs the source build under the mise name, so that
   every tool's `4.1.0` is the same binary; it replaces any 4.1.0 install that lacks YJIT, ZJIT or the release
   revision, and `.agents/setup`, `script/census` and `script/corpus` call it. 4.0.10 from `.agents/setup` is mise's
   precompiled build without ZJIT; for a ZJIT control, `mise uninstall ruby@4.0.10` and build it from source with
   `MISE_RUBY_COMPILE=1 RUBY_CONFIGURE_OPTS="--enable-yjit --enable-zjit --disable-install-doc" mise install ruby@4.0.10`.
2. **CI.** Once `ruby/setup-ruby` resolves `4.1`, apply [ci-4.1.patch](../../bench/upstream/ruby-4.1-switch/ci-4.1.patch) (`profile.yml` only: the full matrix gains 4.1 × Rails 7.2.4 and 8.1.4.1 and its macOS newest row moves to 4.1; the push matrix's newest Linux and macOS rows move from 4.0 to 4.1).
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

## Release 4.1.0 baseline (2026-12-25)

**4.1.0 allocates less than 4.0.10 per request in interpreter and YJIT, and the app suites behave the same.** No new
divergence or regression came up; the one ZJIT increase is known lead C.

**Release.** Tag `v4.1.0` is `149c31e378308005379fb8ccaf649426ebb7a5e1` (checked 2026-12-25; `ruby_4_1` points to
the same commit and the tarball's `revision.h` names it). An earlier tag on `2ed3089e1b` was withdrawn; nothing here
uses it. Tarball sha256 `26d71377347b7d8c608b562684ebdcd052737586da1b0891c4766ec65a6be2d3`, as in `index.txt`.
mise's ruby-build had no 4.1.0 definition yet, so the source build used a hand-written definition with that tarball
and sha, built with step 1's options: `ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM`, YJIT and ZJIT both on.

**CI row applied 2026-12-26.** `ruby/setup-ruby` v1.351.0 (2026-12-25) resolves `4.1` to 4.1.0, so
[ci-4.1.patch](../../bench/upstream/ruby-4.1-switch/ci-4.1.patch) is applied to `profile.yml`. All three 4.1 rows passed in the full matrix
on 2026-12-26, and [README-profile](../../gem/README-profile.md) lists 4.1.

**Census** (allocation counts, a1.medium; no wall time). Rails main `24b33779f4`, 4.1.0 against a 4.0.10 control,
each with its own A/A (all medians 0, no SQL changes). Objects per request,
[full compare](../../bench/upstream/ruby-4.1-switch/release-4.1.0/census-compare.txt):

| Mode | Median change | Workloads down / up (of 27) |
| --- | ---: | ---: |
| interpreter | −37.0 | 22 / 4 |
| YJIT | −31.7 | 23 / 3 |
| ZJIT | −1.0 (Campfire +144) | 14 / 13 |

Campfire's ZJIT increase is the Array from `URI.for(*split(uri), self)` in uri 1.1.2's `rfc3986_parser.rb:135`
(+180 objects over 4.1.0's interpreter, absent on 4.0.10's ZJIT): lead C in [zjit-iseq-leads](zjit-iseq-leads.md),
with the same +179 to +182 seen on master.

Which apps install on 4.1.0:

| App | 4.1.0 | Why |
| --- | --- | --- |
| blog, Campfire | unchanged 4.0 locks | |
| Writebook | with frontier-master overlay | redcarpet 3.6.0 uses `Data_Get_Struct` |
| Lobsters | not run | commonmarker's rb-sys 0.9.124 needs `rb_matchext_struct`; with the overlay it hits the known Rails-main `prefers_color_scheme` error |
| Fizzy | not run | `SystemStackError` in its `uuid_primary_keys.rb` initializer on Rails main; the same on 4.0.10, so not a 4.1 break |

Raw census runs and setup logs: `release-4.1.0/census.tar.xz` and `setup-logs.tar.xz` in lowrail-data
(see [data.tsv](../../data.tsv)).

**Differential.** Label [2026-12-25-v4.1.0-149c31e378](../../bench/upstream/ruby-differential/runs/2026-12-25-v4.1.0-149c31e378/report.md),
8 apps (blog, Campfire, CodeTriage, Fizzy, Hackatime, React starter kit, Thinkroom, Writebook) in interpreter,
YJIT, ZJIT and ZJIT call-threshold 1: 0 differences against its own interpreter run, 0 against
`2026-11-27-vs409-v4.0.9-3e93b23afc` and 0 against `2026-12-21-master-7bc5bc38c7` (same mode on master; on 4.0.9,
interpreter and YJIT matched their own modes, and both ZJIT modes used the 4.0.9 interpreter because that run had no
ZJIT results; see the `cross-*` files). Fizzy (4 errors), Thinkroom (2 failures, 1 error) and Writebook (1 error) fail the same tests in every mode
and in both bases. Not run: Redprints, whose `config/data/cfps.yml` deadline 2026-12-14 has passed so the `list`
step redirects (app data, not Ruby), and the `2026-11-27-409-heavy` apps, which don't run on this orb. Both were
done on 2026-12-29: [Ruby 4.1.0 and the heavy census apps](ruby-4.1-heavy-apps.md) covers their lockfiles and suites.

**Bundler `---`.** `bundle _4.0.23_ install` with a `.bundle/config` holding only `---` passes on 4.1.0, and so does
the default Bundler 4.1.4 switching to the locked 4.0.20.

**Our Ruby PRs.** 19 are in 4.1.0 (15 already in preview2, 3 merged after it, and the ZSV1 change merged 2026-12-22); the 8
open ones reach 4.2 at the earliest. [Inventory](inventory.md#ruby-41-which-of-our-rubyruby-prs-ship-in-410).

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
| Bundler 4.0.x and a `.bundle/config` that holds only `---` | apps that lock Bundler ≤ 4.0.23 | **gone in 4.1.0:** `bundle _4.0.23_ install` and the default `bundle` (4.1.4) auto-switching to a locked 4.0.20 both install with that file (2026-12-25) |
| default net-http 0.10.0 needs net-protocol ≥ 0.3.0, so a lock with net-protocol 0.2.2 breaks every HTTP response | Fizzy and Writebook upstream locks | unchanged in preview2 (net-http 0.10.0, net-protocol 0.4.0 bundled). The census locks already have net-protocol 0.4.0 |
| cbor 0.5.x uses untyped data | Discourse, Flow, Loomio, Mastodon, Sure (webauthn → cose → cbor) | **fixed in a release:** cbor 0.6.2.2 builds and round-trips on preview2, and cose 1.4.0 requires it. The master overlays can drop the `nobu/cbor-ruby` git source for a cose bump |
| tiktoken_ruby 0.0.17 ships magnus 0.8.2 | Discourse | **fixed in a release:** 0.0.18 ships magnus 0.9.0 (not built here) |
| temporalio binaries cap Ruby `< 4.1.dev`; the source gem has no Rust sources | Flow | still capped in 1.13.0; Flow stays blocked until a 4.1 binary ships |
| commonmarker 0.23.x untyped data | Chatwoot | unchanged; the maintainer declined the 0.x port |
| prism became a bundled gem | Rails main without prism in the bundle | fixed in Rails (rails/rails#59611 merged 2026-11-26) |
| old C and Rust extensions that don't build on 4.1 | Writebook (redcarpet 3.6.0, `Data_Get_Struct`), Lobsters (commonmarker's rb-sys 0.9.124, `rb_matchext_struct`) | on 4.1.0, blog and Campfire install from their 4.0 locks unchanged; Writebook and Lobsters need the frontier-master overlay's bumps (redcarpet 3.6.1, commonmarker 2.10.1) |
| ZJIT allocates more objects than the interpreter | Campfire +180, Writebook +60 to +90, Blog +3 to +8 objects per request on preview2 | known leads, not new: `URI.for(*split(uri), self)` into a rest parameter ([regression watch](ruby-4.1-regression-watch.md) #4) and interpolation (Shopify/ruby#1091) |

## Our ruby/ruby PRs in 4.1.0

See [inventory](inventory.md#ruby-41-which-of-our-rubyruby-prs-ship-in-410).
