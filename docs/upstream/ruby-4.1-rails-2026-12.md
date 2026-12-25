# Ruby 4.1 compatibility: Rails' own suites (2026-12-22, rerun on 4.1.0 on 2026-12-25)

**Result on Ruby 4.1.0.** Released Rails runs on 4.1.0, with one remaining break in development error pages. 4.1.0
ships our error_highlight fix ([EH1](../../bench/upstream/pr-queue/items/EH1.md), error_highlight 0.7.4), so an
exception raised in a view of a Rails 8.0.5.2 or 8.1.4.1 app shows Rails' debug page again instead of the generic
"We're sorry" 500 page (7.2.4 has the same code but wasn't run on 4.1.0). Two cases still go wrong in released
Rails, because its `ActionView::Template#spot` looks up the failing node with the prism gem from the app's bundle. If the bundle has no prism, the generic 500 page
is back, since prism is a bundled gem in 4.1 and no longer loads from the standard library. If the bundle has prism
older than 2.2, the page highlights the wrong code. Rails main and both 8.x stable branches fix both cases (they use
4.1's built-in `Ruby::Prism`), but no release has the fix yet; `gem "prism", ">= 2.2"` in the Gemfile works around
both. Everything else that fails only on 4.1 is known, already fixed on a stable branch, a warning, or a test
asserting behaviour Ruby now forbids. Nothing fails only under ZJIT on 4.1.0, or under YJIT or ZJIT on master.

This round refreshes the November runs ([readiness](ruby-4.1-readiness.md), [Rails on master](ruby-master-rails.md)).
The first pass ran on master and preview2 before the release; the suites that broke or changed then ran again on
4.1.0 itself. The release-day work (4.1.0 build, lowrail-profile CI, census baseline, census apps' suites) is in
[ruby-4.1-switch](ruby-4.1-switch.md). The gem half of this round is in [ruby-4.1-gems-2026-12](ruby-4.1-gems-2026-12.md).

## Breaks on 4.1.0, ranked by reach

| # | Break | Only on 4.1? | Reach | Fix or owner |
| ---: | --- | --- | --- | --- |
| 1 | Template errors in released Rails (7.2.4, 8.0.5.2, 8.1.4.1, development only). On preview2 and master every one showed the generic 500 page; 4.1.0 fixes that with EH1. Still on 4.1.0: (a) with prism below 2.2 in the bundle, the debug page highlights the wrong code (`.append=` for `<%= nil.upcase %>` with prism 1.9.0), and Rails' own suites, which lock prism 1.9.0, get 12 `undefined method '[]' for nil` errors in Action View's render tests; (b) with no prism in the bundle, the generic 500 page is back | yes: 4.0.10 shows the right highlight for the same apps | (a) 17 of 20 census apps lock prism 1.9.0 or 1.4.0; (b) apps whose lock has no prism; current irb, rdoc, minitest, rbs and rubocop-ast all pull it in, so a fresh app has it. Among the census apps, Fizzy's Rails pin is affected (its lock has no prism) | rails/rails#59034 on main, on 8-1-stable, and #60713 on 8-0-stable; both stable branches pass on 4.1.0; unreleased. 7-2-stable not fixed and won't be: 7.2 is out of support and gets no new releases. Workaround: `gem "prism", ">= 2.2"`, checked on 8.0 and 8.1, untested on 7.2. The original generic-500 case: our EH1, merged as ruby/error_highlight#90 and in 4.1.0 |
| 2 | Active Support 8.0.5.2 passes `quirks_mode` to json; json 3 rejects it (`ArgumentError: unknown keyword: quirks_mode`): a new 8.0.5.2 app fails its scaffold tests, `to_json`, `assets:precompile` and every page with JSON | no: on 4.0.10 a fresh `rails new` bundle gets json 3.3.2 through rubocop too. On 4.1 even a production-only bundle breaks, since 4.1.0's default json is 3.3.2. Same failure in a fresh 8.0.5.2 app on 4.1.0 | apps on Rails 8.0.x; no census app runs a released 8.0 | known; fixed on 8-0-stable (`2786de26c6`), in no release. Workaround: `gem "json", "< 3"` (checked: a fresh 8.0.5.2 app passes its tests on master with json 2.21.2) |
| 3 | Active Model 8.0.5.2 alias-fallback warnings (`the fallback to Object for alias of 'send' … is deprecated`) and Active Support's `Time.rfc3339` redefinition warning | yes | apps on Rails 8.0; warnings only. They break 23 Railties tests that compare command output | Active Model fixed on 8-0-stable (rails/rails#60526), unreleased; rfc3339 silenced on 8-0-stable |
| 4 | Active Support `Notifications` with a Regexp subscriber (`Ractor::Error: can not copy …Registry`) | preview2 only; passes on 4.1.0 | none on 4.1.0 | Ruby Bug #22267, fixed on master 2026-12-17 and in 4.1.0 |
| 5 | `FileSystemResolverRactorTest` (Action View) and `NamingUsingRelativeModelNameTest#test_accessible_from_a_ractor` (Active Model) on Rails main | yes | test-only: Ractor class-ownership rule (Feature #22226) and I18n in non-main Ractors | rails/rails#58736 open with PR #58742; #58974 closed unmerged (maintainers prefer to wait for i18n). Known since November |
| 6 | Rails' own dev bundles on 8.1, 8.0 and the stable branches don't install: Bundler 2.7.2 (`Pathname::SEPARATOR_PAT`), rbtree 0.4.6 (from sneakers → bunny → sorted_set), and on 8.0.5.2 libxml-ruby 5.0.5 and stackprof 0.2.27 (removed Data API) | yes | Rails contributors only | SEPARATOR_PAT is hsbt's. The others are fixed in released gems: rbtree 0.4.7, libxml-ruby 6.0.0, stackprof 0.2.28. Rails main already locks Bundler 4.0.12 and rbtree 0.4.7 |

Also seen, not a break: with `--zjit`, `config.yjit` still calls `RubyVM::YJIT.enable`, which warns "Only one JIT
can be enabled at the same time". yahonda fixed it on main and the stable branches (rails/rails#60792, #60794) on
2026-12-21. Ruby master's bundled prism is labelled 2.3.0 but built from `7ff20e7095`, three commits after the
2.3.0 tag (a regexp reverse-sync and a `Prism::find` fix-up). The gem half found prism's own regexp parity test
failing on master because of it.

## Break 1 in detail: the debug page on released Rails

[Repro](../../bench/upstream/ruby-4.1-compat-2026-12/rails/repro/eh_gem_node.rb) without Rails:

```text
ruby 4.0.10, error_highlight 0.7.2, prism gem 1.8.2: {first_lineno: 1, first_column: 3, last_lineno: 1, last_column: 7, ...}
ruby 4.1.0-preview2, error_highlight 0.7.2, prism gem 2.1.0: TypeError: Exception is expected
ruby 4.1.0dev cfdfa07f78, error_highlight 0.7.3, prism gem 2.3.0: TypeError: Exception is expected
ruby 4.1.0 149c31e378, error_highlight 0.7.4, prism gem 2.3.0: {first_lineno: 1, first_column: 3, last_lineno: 1, last_column: 7, ...}
```

**On 4.1.0.** The tag's error_highlight 0.7.4 contains EH1 (ruby/error_highlight#90, merged 2026-12-23 as `6fa2999ac2`,
synced into ruby/ruby as `df2773e72b` before the tag). The debug page for `<%= nil.upcase %>` in a fresh app now
depends on the prism the app bundles
([check with spans](../../bench/upstream/ruby-4.1-compat-2026-12/rails/repro/debug_page_spans.rb); the app without
prism comes from [noprism_app.sh](../../bench/upstream/ruby-4.1-compat-2026-12/rails/repro/noprism_app.sh)):

| App on 4.1.0 | prism in the lock | Page | First highlight |
| --- | --- | --- | --- |
| fresh 8.1.4.1 | 2.3.0 | debug page | `.upcase` |
| fresh 8.0.5.2 | 2.3.0 | debug page | `.upcase` |
| 8.1.4.1 with `gem "prism", "1.9.0"` | 1.9.0 | debug page | `.append=` (wrong) |
| 8.1.4.1 with Fizzy-era irb 1.14.3 and rdoc 6.10.0, no RuboCop | none | generic 500 page | none |
| the same plus `gem "prism", ">= 2.2"` | 2.3.0 | debug page | `.upcase` |
| the same without it, on 4.0.10 | none (prism 1.8.2 loads from the standard library) | debug page | `.upcase` |

* **Wrong highlight:** a node id comes from the prism Ruby compiled the template with. Released Rails parses the
  template again with the bundle's prism gem and looks for the same id. 4.1.0's prism numbers nodes like prism gem
  2.2 and 2.3; with 1.9.0, 2.0.0 or 2.1.0 the id for `x.upcase` names the local variable read `x`
  ([probe](../../bench/upstream/ruby-4.1-compat-2026-12/rails/repro/prism_node_ids.rb)), and
  error_highlight returns nil for it. That nil is what Action View's render tests trip over in the 8.1.4.1 and
  8.0.5.2 suites (they lock prism 1.9.0). On 4.0.10 the same mismatch already hits apps that bundle prism 2.3.0.
* **Generic 500 page:** prism is a bundled gem in 4.1 (it already was in preview2 and master; EH1's `TypeError` hid
  this case there). Under Bundler, `require "prism"` in `Template#spot` raises `LoadError` when the lock has no
  prism, and the debug page fails. Ruby's warning says as much: "prism used to be loaded from the standard library,
  but is not part of the default gems since Ruby 4.1.0". Action View's render parser falls back to Ripper, so
  only the error page breaks.
* **Fix:** rails/rails#59034 uses `Ruby::Prism`, which 4.1.0 defines, so neither case reaches the gem. 8-1-stable
  `6349c12a1f` and 8-0-stable `b8895eef98` pass Action View and Action Pack on 4.1.0 with the same prism 1.9.0 lock.
  No release has it; 7-2-stable still requires the gem. Until a release, `gem "prism", ">= 2.2"` in the Gemfile
  fixes both cases on 8.0 and 8.1; it is untested on 7.2. Nothing to build: the fix exists and only needs a Rails
  release.

**Before the release.** `<%= nil.upcase %>` in a view of a fresh 8.1.4.1 app returns the debug page on 4.0.10. On master it
returns `public/500.html`, with nothing in the log about why
([check](../../bench/upstream/ruby-4.1-compat-2026-12/rails/repro/debug_page_template_error.rb)). The
`TypeError` is raised inside `ActionDispatch::ExceptionWrapper#extract_source` while the debug page is rendered.

* **Cause:** error_highlight `ae50da6cc4` ("Prefer Ruby::Prism", 2026-10-08) checks a node against `Ruby::Prism::Node`
  when the interpreter defines `Ruby::Prism`. `ActionView::Template#spot` in 7.2.4, 8.0.5.2 and 8.1.4.1 parses the
  compiled template with the prism gem, a different class, and passes that node. Kevin Newton's `1f81215834`
  (2026-12-15) kept the same check.
* **Fix in Rails:** rails/rails#59034 (main, 2026-10-12) uses `Ruby::Prism` when it exists, and 8-1-stable and
  8-0-stable have it (#60713 for 8.0). 8-1-stable and 8-0-stable pass these tests on 4.1 in this round. No release
  has it, and 7-2-stable doesn't.
* **Fix in error_highlight (EH1):** accept prism gem nodes too, plus a test. Branch
  `thomasklemm/accept-prism-gem-nodes` @ `9ce0864c13` on error_highlight master `1f81215834`. error_highlight's suite
  on both parsers: base 122, head 123 tests, 0 failures on 4.0.10, preview2 and master. The new test fails without
  the fix on 4.1. The patched gem in a fresh 8.1.4.1 app on master brings back the debug page with `.upcase`
  highlighted. Astra asked for four exact changes on `86de5522e0` (a Gemfile entry so the test runs under
  `bundle exec rake` on 4.1, an omit on Rubies without `Ruby::Prism`, a simpler node lookup, no code comment). All
  four are adopted verbatim in `9ce0864c13`, which keeps the approval. Its differential probe of 98 gem-node cases
  matched built-in nodes. Thomas opened it as ruby/error_highlight#90; it merged on 2026-12-23 and is in 4.1.0.
* **Limit:** when the bundle's prism gem numbers nodes differently from `Ruby::Prism`, Rails' own lookup can pick the
  wrong node. Astra saw `.to_s` highlighted for `1.to_s; nil.upcase` with prism 2.1.0 on master. EH1 brings back the
  page; only Rails' `Ruby::Prism` change makes the highlight exact.
* **Timing:** error_highlight is a default gem, so EH1 had to reach ruby/ruby before the tag. It did (`df2773e72b`).
  We don't build a 7-2-stable backport of #59034: Rails' maintenance policy supports only 8.1.x and 8.0.x and
  releases no new versions of unsupported series, so a backport would never reach 7.2 apps.

## Pins and method

* **Rubies**, built here with `--enable-yjit --enable-zjit --disable-install-doc`
  ([build-rubies.sh](../../bench/upstream/ruby-4.1-compat-2026-12/rails/build-rubies.sh)):
  * master: `ruby 4.1.0dev (2026-12-22T10:40:41Z HEAD cfdfa07f78) +PRISM [x86_64-linux]` (json 3.3.1,
    error_highlight 0.7.3, RubyGems and Bundler 4.1.3).
  * preview2: `ruby 4.1.0dev (2026-12-08T01:42:29Z HEAD 30054fe83a) +PRISM [x86_64-linux]` (json 3.2.0, Bundler 4.1.1).
  * 4.1.0: `ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]`, from the `v4_1_0` tag once its
    tarball was published (json 3.3.2, error_highlight 0.7.4, bundled prism 2.3.0, RubyGems and Bundler 4.1.4).
  * Control: mise's `ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]`.
* **Rails trees**, one worktree per tree, Ruby and JIT mode: main `e83516d0b1` (2026-12-22), 8-1-stable `6349c12a1f`,
  8-0-stable `b8895eef98` (both 2026-12-21), v8.1.4.1, v8.0.5.2. The 8.x lockfiles get two dev-only changes so they
  install on 4.1, the same lock on every Ruby: rbtree 0.4.6 → 0.4.7 (and on 8.0.5.2 libxml-ruby 5.0.5 → 6.0.0 and
  stackprof 0.2.27 → 0.2.28). They also run Bundler 4.0.12 on the 4.1 Rubies in place of the locked 2.7.2.
* **Suites:** activesupport, activemodel, activerecord (sqlite3; sqlite3-ractor on main; PostgreSQL 17 on main and
  8.1.4.1), actionpack, actionview (template and both integration tasks), actionmailer, actionmailbox, activejob
  (inline, async, test), actioncable, activestorage, actiontext, railties. Seed 4242, 3 parallel workers (railties
  on 8.x: 1). Each Ruby has its own Redis and memcached; Active Support ran alone per Ruby.
* **Modes:** the interpreter on every tree and Ruby. YJIT and ZJIT on master for main, 8-1-stable and 8.1.4.1. YJIT on
  4.0.10 for the same trees, and ZJIT on preview2 for main. 8.0 got no JIT pass: no JIT difference showed on the
  newer trees, and 8.0 is out of maintenance.
* **Rerun on 4.1.0:** the suites that broke or changed. On 8.1.4.1: Action View, Action Pack and Railties, with the
  interpreter and ZJIT, and Active Support. On 8.0.5.2: Action View, Action Pack, Active Support and Railties. On main: Action View,
  Active Model and Active Support, Action View and Active Support also under ZJIT. Action View and Action Pack on
  8-1-stable and 8-0-stable. Both new apps, and the debug page in the six app variants above. 8.1.4.1's Railties also ran
  again on 4.0.10, since the first-round control stopped partway.
* **New apps:** `rails new` with 8.1.4.1 and 8.0.5.2 on each Ruby, then scaffold, `db:prepare`, `bin/rails test`,
  eager load plus JSON, `assets:precompile` and a request to the running server
  ([newapp.sh](../../bench/upstream/ruby-4.1-compat-2026-12/rails/newapp.sh)). 8.1.4.1 passes every step on all
  four Rubies, 4.1.0 included; 8.0.5.2 fails from the tests on (break 2), on 4.1.0 too.
* **Comparison:** per test name and new warning lines, against the 4.0.10 run of the same tree and mode
  ([compare.rb](../../bench/upstream/ruby-4.1-compat-2026-12/rails/compare.rb)).
* **Raw runs:** every log, the comparisons, the lockfiles and per-run totals in
  [lowrail-data `90c7592`](https://github.com/thomasklemm/lowrail-data/blob/90c75922ed53215dff6e3af1c89fe3b64a5deb1d/bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-22.tar.xz)
  (`bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-22.tar.xz`, orb paths rewritten to `~/`). The 4.1.0
  rerun, with its comparisons, lockfiles, new-app and debug-page checks and the 4.0.10 Railties control, is in
  [lowrail-data `4240c1f`](https://github.com/thomasklemm/lowrail-data/blob/4240c1f2709e946577699a51eb0fb6aad3316312/bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-25-v410.tar.xz)
  (`bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-25-v410.tar.xz`).

## On 4.1.0, against 4.0.10

* **8.1.4.1:** Action Pack and Active Support match. Railties fails the same tests as on 4.0.10, with the interpreter
  and with ZJIT. Action Pack's debug-page test, which failed on master, passes. Action View has row 1's 12 errors.
  New warnings only: irb 1.18.0's alias fallback (irb 1.19.0 removes the alias) and capybara 3.40.0's
  `URI::RFC3986_PARSER.make_regexp` (fixed on capybara master `53e7254c52` in 2024, unreleased).
* **8.0.5.2:** Action Pack matches. Action View has row 1's 12 errors. Railties has the same 23 output-test failures
  as on master (row 3) and nothing else. Active Support differs only in memcached tests, plus row 3's rfc3339
  warning. The new app fails from the tests on (row 2); its debug page works. Its lock's mail 2.8.1 warns about
  `URI::RFC3986_PARSER.escape`; mail 2.9.0 fixes that, and 18 of 20 census apps lock 2.9.x.
* **Rails main:** Action View, Active Model and Active Support match except row 5, plus one Redis connect timeout
  that ZJIT's run doesn't repeat. Row 4 passes.
* **8-1-stable and 8-0-stable:** Action View and Action Pack pass completely.
* **ZJIT:** Action View, Action Pack and Railties on 8.1.4.1, and Action View and Active Support on main, fail the
  same tests as the interpreter.

## Before the release, on master and preview2

* **Rails main:** every suite matches 4.0.10 except row 5, plus row 4 on preview2. Active Record on PostgreSQL passes
  on all three. Railties matches once PostgreSQL listens on its default socket.
* **8-1-stable and 8-0-stable:** no 4.1-only failure in any suite, Railties included. Their template-error tests pass,
  which confirms the Rails-side fix.
* **8.1.4.1:** only row 1. Active Record on PostgreSQL passes on all three.
* **8.0.5.2:** rows 1 and 3, the warnings from row 3, and row 2 in the new app. Its own suite pins json 2, so the
  json break doesn't show there.
* **YJIT and ZJIT:** no test fails only under a JIT on master, on any tree run. Two failures seen once did not repeat
  when rerun: `DescendantsTrackerTest` with garbage-collected classes (8.1.4.1 under ZJIT; 10 of 10 pass in both
  modes) and an Active Record Ractor deadline test (main on preview2, under load; 5 of 5 pass on every Ruby).

## Not run, or noise

* **Not run:** MySQL and Trilogy adapters (no MySQL in the orb), the JavaScript package tests (no yarn), Active
  Storage's cloud services, a JIT pass on 8.0, PostgreSQL on 8-1-stable, 8-0-stable and 8.0.5.2, arm64.
* **Environment noise, on 4.0.10 as well:** memcached store tests vary from run to run on every Ruby and tree.
  8.x Railties' parallel-test tests hang on every Ruby (rails/rails#59037, fixed on main); a watchdog killed them
  after 5 minutes. 8.0.5.2's net-imap 0.5.10 raises the same 235 `Ractor::IsolationError`s on 4.0.10. 8.1.4.1's lock
  pairs json 3.0.1 with Sprockets 4.2.2 (`unknown keyword: create_additions`) on every Ruby. Railties' dbconsole and
  SQL-structure tests need the `sqlite3` command-line tool, which the orb lacks, and its app-update generator tests
  can't find importmap-rails in the test bundle; both fail the same way on 4.0.10.
* **Not rerun on 4.1.0:** the suites that matched 4.0.10 on master and preview2 (Active Record, Action Mailer,
  Action Mailbox, Active Job, Action Cable, Active Storage, Action Text, and every suite on the stable branches
  except Action View and Action Pack), and YJIT. The first-round control for 8.1.4.1's Railties on 4.0.10 stopped
  partway, so the 4.1.0 comparison uses a full rerun on 4.0.10 instead.

## Next

Nothing to build on the Rails side: every remaining break has a fix on a Rails stable branch and needs a release.
No 7-2-stable backport of rails/rails#59034: Rails' maintenance policy lists only 8.1.x and 8.0.x as supported and
gives unsupported series no new versions, so a backport would not reach 7.2 apps through a release. 7.2 apps on 4.1
keep break 1; the `gem "prism", ">= 2.2"` workaround is untested on 7.2.
