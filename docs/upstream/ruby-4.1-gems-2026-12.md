# Ruby 4.1.0 and the gems the census apps use (2026-12)

Ruby 4.1.0 was released on 2026-12-25. This page checks the latest release of each gem we track, using its own suite
and lockfile, on 4.1.0, on 4.1.0-preview2, on the master build it was preparing from, and on Ruby 4.0.10 as the
control. Rails' own suites on the same Rubies are in the coordinator's write-up; release-day census work is in
[ruby-4.1-switch](ruby-4.1-switch.md). The November rounds ([readiness](ruby-4.1-readiness.md),
[ecosystem](ruby-4.1-ecosystem.md), [gems-on-master](gems-on-master.md)) are not repeated.

**Two gems break on 4.1 in code users run, and neither needs a fix from us.** The prism gem disagrees with the
4.1.0 regexp parser about the encoding of regexps with non-ASCII bytes in comments; prism main already fixes it,
unreleased. mobility requires `tsort` without declaring it, which Rails apps never hit because railties declares it.
Everything else that fails on 4.1.0 and passes on 4.0.10 is a test that asserts old behaviour (nokogiri, redis-client,
stackprof, pry, ruby-prof), a development dependency that no longer builds (eventmachine, byebug 11, bluecloth and
others), an old lockfile, a harness effect, or a known break someone else owns. We built no fix. 4.1.0 also now warns
when anything turns on `GC.auto_compact`, a deliberate change from release day.

We ran 260 of 262 queued gems: the 89 November, native and contributed gems and the 173 most common gems in the census
lockfiles. **Every one installs on 4.1.0, and 26 do worse there than on 4.0.10**; the table and the last section give
each one's cause. 155 pass their own suite on 4.1.0 as on 4.0.10, 24 more fail the same tests on both, and 55 couldn't
run their suite on either Ruby. Every break below reproduces on the 4.1.0 release. None comes from YJIT or ZJIT: every
gem that ran with `--zjit` or `--yjit` gave the same results as without, except rubocop's two server tests under
`--zjit` (below).

## Breaks, by census reach

"Apps" counts the 21 census lockfiles that lock the gem at any version.

| Gem (version) | Apps | What fails on 4.1 | Kind | Fix or owner |
| --- | ---: | --- | --- | --- |
| nokogiri 1.19.8 | 21 | 4 `TestVersionInfo` errors | Test only | Fixed on nokogiri main, not released |
| globalid 1.5.0 | 21 | 35 errors: Active Support 8.0.3 with json 3 | Known | Coordinator's (Rails side) |
| websocket-driver 0.9.2 | 20 | Test bundle: eventmachine 1.2.7 doesn't build | Dev dependency | eventmachine main fixed; release requested in an open issue |
| prism 2.3.0 | 19 | `RegexpParityTest#test_encoding_cases` | **Real**, edge case | Fixed on prism main, not released |
| propshaft 1.3.2 | 14 | Its lockfile's railties 8.0.2: `LoadError tsort` | Old lock | Clean with railties 8.1.4.1 |
| webmock 6.0.0 | 14 | Test bundle: eventmachine 1.2.7 (through em-http-request) doesn't build | Dev dependency | As websocket-driver |
| redis-client 0.32.0 | 11 | `test_gc_safety`: the new `GC.auto_compact` warning, which its suite raises as an error | Test only | None yet; Ruby change from release day |
| factory_bot_rails 6.5.1 | 11 | Its lockfile's railties 8.0.2.1: `LoadError tsort` | Old lock | As propshaft |
| stackprof 0.2.28 | 10 | `test_object_allocation` gets 3 samples, expects 4 | Test only | None; held |
| importmap-rails 2.2.3 | 8 | Its lockfile: byebug 12 doesn't build, then net-protocol 0.2.2 | Old lock | Clean with byebug 13 and net-protocol 0.4.0 |
| redcarpet 3.6.1 | 8 | Test bundle: bluecloth 2.2.0 doesn't build | Dev dependency | bluecloth abandoned |
| pry 0.16.1 | 7 | `syntax_checking_spec` counts 1 expected error, output has 2 | Test only | None; held |
| orm_adapter 0.5.0 | 6 | Test bundle: bson_ext 1.12.5 doesn't build | Dev dependency | bson_ext abandoned |
| vite_ruby, vite_rails 3.11.1 | 6 | Their lockfile's nio4r 2.5.9 doesn't build (suite fails on 4.0.10 too) | Old lock | nio4r 2.7 builds |
| net-protocol 0.2.2 | 5, 2 of them without net-http | `NameError Net::ReadLimitExceeded` with the default net-http | Old lock | Fixed in net-protocol 0.3.0; a RubyGems PR adds a warning |
| stackprof 0.2.27 and older | 3 | Doesn't build | Old release | Fixed in 0.2.28 |
| ferrum, cuprite, cose, openssl-signature_algorithm, shoulda-matchers, webauthn | 3 to 6 | Development Gemfiles or gemspecs pin byebug ~> 11 | Dev dependency | None; held |
| herb 0.11.3 | 2 | Test bundle: lipgloss 0.2.2 doesn't build | Dev dependency | Usual pre-release platform cap |
| ruby-prof 2.0.5 | 2 | `test_allocations` counts 22, expects 20±1 | Test only | None; held |
| byebug 11.1.3 | 1 (chatwoot) | Doesn't build | Old release | byebug 13 builds |
| bluecloth 2.2.0 | 1 (codetriage) | Doesn't build | Abandoned | None |
| mobility 1.3.2 | 0 | 59 `LoadError tsort` | **Real** | None; held as MOB1 |
| rubydex 0.4.4 | 0 | 1 error: Mocha ENV stubbing | Known | floehopper |

App lockfiles that can't bundle on 4.1.0 as committed, for the census switch: chatwoot (byebug 11.1.3, stackprof
0.2.25), lobsters and sure (stackprof 0.2.27), codetriage (bluecloth 2.2.0 at runtime). Fizzy and Writebook lock
net-protocol 0.2.2 without net-http, so anything in them that hits `Net::ReadLimitExceeded` raises `NameError`.

## The two real breaks are fixed upstream or out of reach

**prism 2.3.0.** ruby/ruby [`de8acb2c99`](https://github.com/ruby/ruby/commit/de8acb2c99) (2026-12-14) makes
non-ASCII bytes in an extended-mode regexp comment set the regexp's encoding. The prism gem 2.3.0 still reports
US-ASCII, so a tool that parses with the prism gem sees a different encoding than the 4.1.0 runtime for such a
regexp. It fails on master and 4.1.0 (also with `--zjit`) and passes on preview2, which predates the change. prism
main fixed it on 2026-12-18 in [`7ff20e7095`](https://github.com/ruby/prism/commit/7ff20e7095) ("Reverse-sync regexp
updates from CRuby"); no prism release contains it yet. Repro: `repro/regexp_comment_encoding.rb`.

**mobility 1.3.2.** `lib/mobility/plugin.rb` requires `tsort`, a bundled gem since 4.1, and the gemspec doesn't
declare it, so under Bundler every plugin load raises `LoadError`. Rails apps don't hit it, because railties 7.1.6,
7.2.3.1, 8.0.3 and later and 8.1 declare `tsort`; railties 8.0.2 doesn't. No census app locks mobility, its last
release is from January 2025, and nobody has reported it. The fix is one `add_dependency "tsort"` line. We held it
under DECISIONS' relevance rule: no census reach and an inactive maintainer. Its CONTRIBUTING has no AI ban.

## Tests that assert old behaviour

* **nokogiri** `TestVersionInfo`: the test runs `bundle exec ruby -rjson`, and on 4.1 `-rjson` loads the default
  json before `bundler/setup`. Ruby made that intentional (our ruby/ruby report was closed as such). nokogiri changed
  the test on main in September; 1.19.8 (2026-12-24) still ships the old one. Repro:
  `repro/bundle_exec_dash_r_default_gem.sh`.
* **stackprof** `test_object_allocation`: 4.0 records two object samples per `Object.new` on both lines, 4.1 records
  two and then one. The test pins an internal count. Repro: `repro/stackprof_object_samples.rb`.
* **ruby-prof** `MeasureAllocationsTest#test_allocations`: plain `GC.stat` deltas of the profiled methods are the same
  on 4.0.10 and 4.1, so the two extra allocations are in what ruby-prof's allocation mode counts on 4.1, not in the
  profiled code. Repro: `repro/allocations_per_method.rb`.
* **redis-client** `test_gc_safety`: 4.1.0 warns "GC.auto_compact is experimental, and may degrade performance and
  stability" (category `:experimental`, on by default) when `GC.auto_compact` is set to true. ruby/ruby
  [`b54eac3232`](https://github.com/ruby/ruby/commit/b54eac3232) (Feature #22782) added it on 2026-12-25, after the
  master build we tested, so only 4.1.0 shows it. redis-client turns warnings into errors in its tests; nokogiri's
  compaction test prints the same warning and passes. Any app that sets `GC.auto_compact = true` now prints it at boot.
* **pry** `syntax_checking_spec`: the spec counts the expected errors with `Prism.parse` when `Prism` happens to be
  defined, and otherwise counts "unexpected" in the `SyntaxError` message, which finds 1 of the 2 errors. On 4.0.10,
  `SyntaxError#detailed_message` (syntax_suggest 2.0.3) requires the prism gem as a side effect. 4.1 builds the parser
  in as `Ruby::Prism`, and syntax_suggest 3.1.0 aliases it instead, so `Prism` stays undefined and the spec takes the
  other branch. It fails alone too and passes with `-rprism`; pry's output is the same on both Rubies. Repro:
  `repro/prism_loaded_by_syntax_error.rb`.

## Development dependencies that no longer build

`repro/blockers.sh` installs each one on 4.1.0. eventmachine 1.2.7, bluecloth 2.2.0, byebug 11.1.3 and stackprof
0.2.27 and older fail to compile, because 4.1 removed `Data_Wrap_Struct`-era APIs and the old postponed-job API.
byebug 13 and stackprof 0.2.28 build. byebug 12 (importmap-rails' lock), hiredis 0.6.3 (redis-client's benchmark
group), commonmarker 0.21 (chunky_png's docs site) and bson_ext 1.12.5 (orm_adapter) fail the same way. The gems
that depend on them install and load on 4.1.0; only their own test bundles fail. eventmachine main has the fix and
an open issue asks for a release. ratatui_ruby 1.5.2 (sidekiq's `tui` group) carries the usual pre-release cap: its
binaries stop below 4.1 and its source needs a newer rb-sys. herb's lipgloss and the parsanol chain
(rubocop-spellcheck in hashie's and slack-ruby-client's development groups) carried the same caps on master; on 4.1.0
their binaries install.

## Ran clean

`*` marks gems that also ran with `--zjit` on 4.1.0, with the same result as without.

**Passes on 4.1.0 as on 4.0.10 (155):** cbor 0.6.2.2 (specs through rspec 3), addressable 2.10.0, ast 2.4.3, auth-sanitizer 0.2.7, base64 0.3.0, bcrypt 3.1.22*, bcrypt_pbkdf 1.1.2*, benchmark 0.5.0, bigdecimal 4.1.4*, bindata 3.0.1, blind_index 2.8.1, bootsnap 1.27.0*, builder 3.3.0, bundler-audit 0.9.3, cgi 0.5.2*, childprocess 5.1.0, coderay 1.1.3, commonmarker 3.1.0*, concurrent-ruby 1.3.8*, connection_pool 3.0.3*, crack 1.0.1, crass 1.0.10, css_parser 3.8.0, csv 3.4.0, database_cleaner-core 2.1.0, date 3.7.1*, devise 5.0.4*, diff-lcs 2.1.0, docile 1.4.1, dotenv 3.2.0, dotenv-rails 3.2.0, drb 2.3.2, dry-cli 2.0.0, ed25519 1.4.0*, erb 6.1.0*, event_stream_parser 1.0.2, factory_bot 6.7.0*, faker 3.8.0, faraday-multipart 1.2.0, faraday-net_http 3.5.0, faraday-retry 2.4.0, ffi 1.17.4*, graphql 2.6.16*, hashdiff 2.0.1, hashie 6.1.0*, htmlentities 4.4.2, i18n 1.15.2*, image_processing 2.3.1, inertia_rails 3.24.0, io-console 0.9.6*, irb 1.19.0, jmespath 1.7.0, json 3.3.2*, jwt 3.5.0, kaminari-core 1.3.3, language_server-protocol 3.17.0.6, listen 3.10.1, lograge 0.16.0, loofah 2.25.3, mail 2.9.1*, matrix 0.4.3, mime-types 3.7.1, mini_magick 5.4.1, multi_json 1.21.2, multi_xml 0.9.1, mutex_m 0.3.0, net-http 0.11.1, net-imap 0.7.0, net-pop 0.1.2, net-protocol 0.4.0, net-smtp 0.5.2, nio4r 2.7.5*, oauth2 2.1.0, oj 3.17.8*, omniauth 2.4.3, omniauth-oauth2 1.10.2, omniauth-rails_csrf_protection 2.0.1, openssl 4.1.0*, opentelemetry-api 1.12.0, opentelemetry-sdk 1.14.0, ostruct 0.6.3, pagy 43.8.16, parallel 2.3.0, posthog-ruby 3.51.2, pp 0.6.4, prettyprint 0.2.1, psych 5.5.5*, public_suffix 7.1.0, puma 8.2.0*, pundit 2.5.2, racc 1.8.1*, rack 3.2.9*, rack-protection 4.2.2, rack-proxy 2.0.2, rack-session 2.1.2, rack-test 2.3.0, rackup 2.3.1, rails_vite 0.4.1, rake 13.4.2, ransack 6.1.3*, rb-inotify 0.11.1, rbs 4.3.0*, rbtrace 0.5.5*, rdoc 8.2.0, reline 0.8.0, request_store 1.7.0, responders 3.2.1, retriable 5.0.2, rexml 3.5.3, rotp 6.4.0, rouge 5.1.0, rqrcode 3.2.0, rqrcode_core 2.1.0, rspec-core 3.13.7*, rspec-expectations 3.13.6, rspec-support 3.13.8, rubocop-factory_bot 2.28.0, rubocop-performance 1.27.0, rubocop-rails 2.38.0, rubocop-rspec 3.11.0, ruby-progressbar 1.13.0, ruby2_keywords 0.0.5, sanitize 7.0.4, securerandom 0.4.1, sentry-ruby 7.3.0, sidekiq 8.1.8*, simpleidn 0.3.0, slack-ruby-client 3.4.0, snaky_hash 2.0.11, solid_cable 4.1.0, sprockets 4.4.1*, sqlite3 2.10.2*, stringio 3.2.3*, strscan 3.2.0*, test-prof 1.7.1, thor 1.5.0*, tiktoken_ruby 0.0.18*, timeout 0.6.1, tsort 0.2.0, tzinfo 2.0.6, tzinfo-data 1.2026.6, unf_ext 0.0.9.1*, unicode-display_width 3.3.0, unicode-emoji 4.3.0, uniform_notifier 1.18.1, uri 1.1.4, vernier 1.13.0*, version_gem 1.1.19, web-console 4.3.0, webrick 1.9.2, websocket 1.2.11, websocket-extensions 0.3.0, xpath 3.2.0, yard 0.9.47, zeitwerk 2.8.3*.

**Fails the same tests on 4.0.10 and 4.1.0 (24):** active_record-acts_as 5.2.0, annotaterb 4.26.0, brakeman 8.1.1, caxlsx 4.5.0, chunky_png 1.4.0, cuprite 1.0, duel 0.4.0, faraday 2.17.0*, foreman 0.90.0, letter_opener 1.10.0, memory_profiler 1.1.0, mini_mime 1.1.5, mini_portile2 2.8.9, msgpack 1.8.8*, pg 1.7.1*, pg_query 18.1.0*, rspec-rails 8.1.2, scenic 1.9.0, sentry-rails 7.3.0, ssrf_filter 1.6.0, tapioca 0.20.0, trilogy 2.13.3*, turbo-rails 2.0.23, warden 1.2.9. These are environment failures (ports, services, network) and tests that already fail on 4.0.10; cuprite and chunky_png ran with byebug and the jekyll groups dropped.

Load checks: 17 Rails plugins and engines fail the plain `require` on both Rubies because they need Rails loaded first; their suites decide.

## Couldn't run

* **skylight 7.2.0** suite: its native agent calls Skylight's API and hangs, on 4.0.10 too. Installs and loads.
* **lago-expression**: not on rubygems.org.
* **Test setup fails on 4.0.10 too (24):** aws-eventstream 1.4.1, bullet 8.3.1, byebug 13.0.0, cancancan 3.7.1, capybara 3.40.0, digest-crc 0.7.0, erubi 1.13.1, faraday-follow_redirects 0.5.0, fast_blank 1.0.1, json_schemer 2.5.0, launchy 3.1.1, minitest 6.1.0, rack-attack 6.8.0, rack-cors 3.0.0, rack-mini-profiler 5.0.2, rainbow 3.1.1, rspec-mocks 3.13.9, rubocop-rails-omakase 1.1.0, ruby-vips 2.3.0, solid_cache 1.0.10, solid_queue 1.7.2, terminal-table 4.1.0, thruster 0.1.29, tilt 2.10.0. Their Gemfiles pin Bundler below 3, have no Gemfile at the repository root, or lock stringio 3.1.2, which doesn't build on 4.0. They all install on 4.1.0.
* **Suite stops before running tests, on both Rubies (30):** aws-partitions 1.1327.0, aws-sdk-core 3.278.1*, aws-sigv4 1.12.1, bindex 0.8.1*, cells-rails 0.1.6, cose 1.4.0, datadog 2.50.0*, et-orbi 1.4.2, fugit 1.14.0, google-protobuf 4.37.1* (needs bazel-generated sources), jbuilder 2.15.1, letter_opener_web 3.0.0, lint_roller 1.1.0, logger 1.7.0, mime-types-data 3.2026.1222, multipart-post 2.4.1, parser 3.3.14.0*, raabro 1.5.0, redis 6.1.1, regexp_parser 2.13.4, rubocop-ast 1.54.0*, rubyzip 3.9.0, scimitar 2.15.0, scout_apm 7.1.1*, selenium-webdriver 4.55.0, simplecov 1.3.3, stimulus-rails 1.3.4, stripe 22.0.0, useragent 0.16.11, with_advisory_lock 7.6.0. Mostly missing services, credentials or a test layout the runner doesn't parse; no 4.1-only difference in exit status or output.
* **method_source**: no repository in its gem metadata.
* **tapioca** `--zjit`: skipped for time (25 minutes per pass); plain 4.1.0 matches 4.0.10.

## Not 4.1 breaks

* puma's `test_shutdown_drains_output_and_returns_exit_status` is flaky on 4.0.10 too: run alone it failed 2 of 3
  times there. A `TERM` trap that writes to `STDOUT` right after the main thread's `puts` raises
  `deadlock; recursive locking` in 47 of 50 runs on both 4.0.10 and preview2 (`repro/trap_write_recursive_lock.rb`).
  Puma passes on 4.1.0.
* pg (one nonblocking COPY timeout) and ferrum (three port failures) failed only during parallel runs and passed
  rerun alone. trilogy has two environment failures on every Ruby.
* debug fails 4 subprocess tests on 4.1.0 with a lock resolved on 4.0.10 (debug commits none): the subprocess
  activates the rbs 4.4.0 and rdoc 8.2.0 that 4.1.0 bundles before Bundler, which then refuses the locked rbs 4.3.0
  and rdoc 8.1.0. A lock resolved on 4.1.0 passes 49 of 49. Master bundles rbs 4.3.0, which is why it passed there.
* Three failures came from the harness. tapioca installs bundler into the shared bundle path, which made rbs'
  subprocess tests load Bundler twice; rubocop's Gemfile switches to a sibling `rubocop-ast` checkout when one
  exists, and ours was unbuilt. Both pass on 4.1.0 rerun without them. marcel checks that two of its lockfiles name
  the same Bundler, and `bundle install` on 4.1.0 rewrote one of them to 4.1.4.
* rubocop 1.93.0 with `--zjit` only: `rubocop --start-server` calls `RubyVM::YJIT.enable`, so with ZJIT on the server
  prints "Only one JIT can be enabled at the same time." to stderr (ZJIT stays on). The LSP banner test expects no
  `+ZJIT`. Both fail only under `RUBYOPT=--zjit`; no rubocop issue mentions the first.
* duel's rake-task test matches `/duel/` against the path, so it fails when the checkout directory is named `duel`.
* nokogiri's JIT runs execute 4 fewer tests than its plain runs, with no failures; we didn't find why.

## Pins and method

* **Rubies**, all built here from source with `--enable-yjit --enable-zjit --enable-shared`:
  * 4.1.0: `ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]`, tag `v4.1.0` at
    [`149c31e378`](https://github.com/ruby/ruby/commit/149c31e378308005379fb8ccaf649426ebb7a5e1), RubyGems and Bundler 4.1.4.
    The tag that briefly pointed at `2ed3089e1b` was never used.
  * master: `ruby 4.1.0dev (2026-12-22T10:40:41Z HEAD cfdfa07f78) +PRISM [x86_64-linux]`, RubyGems 4.1.3.
  * preview2: `ruby 4.1.0dev (2026-12-08T01:42:29Z HEAD 30054fe83a) +PRISM [x86_64-linux]`, RubyGems 4.1.1.
  * Control: mise's `ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]` (YJIT, no ZJIT), RubyGems 4.0.20.
* **Per gem:** the latest rubygems.org release is installed with its dependencies into an empty gem home and
  required. The repository is cloned at the release tag and its own suite runs with its own `Gemfile.lock`; where the
  repository commits none, the lock resolved on 4.0.10 is used for every Ruby. Each Ruby has its own checkout and
  bundle path. Native-code and metaprogramming-heavy gems get a `--zjit` suite pass on master and on 4.1.0, and json
  and nokogiri a `--yjit` pass on master and 4.1.0.
* **Order:** the November suites and the native extensions first, then the gems in our
  [ledger](contributions.md), on 4.0.10, preview2 and master; then all of them again on 4.1.0;
  then the most common gems in the 21 census lockfiles (the 20 apps at their `script/corpus` pins plus Blog, gathered
  as `sweep.sh` does), most common first, on 4.0.10 and 4.1.0.
* **Comparison:** per test by name, against 4.0.10. A failure counts only when 4.0.10 passes it. Failures that also
  occur on 4.0.10, or that passed when rerun alone on an idle orb, are listed as environment.
* **Scripts and raw runs:** [bench/upstream/ruby-4.1-compat-2026-12/gems](../../bench/upstream/ruby-4.1-compat-2026-12/gems):
  `compat.rb` (runner), `overrides.rb` (per-gem suite commands and setup), `compare.rb`, the queue files, `repro/`
  and `summary.tsv`. Raw logs, results and generated lockfiles:
  [`raw.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/271c8e26a43c1d5761209885d205e50450e65a71/bench/upstream/ruby-4.1-compat-2026-12/gems/raw.tar.xz)
  in lowrail-data (size and SHA-256 in [data.tsv](../../data.tsv)).
