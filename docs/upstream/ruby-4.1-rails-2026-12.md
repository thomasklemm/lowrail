# Ruby 4.1 compatibility: Rails' own suites (2026-12-22)

**Result.** One break reaches released Rails apps on Ruby 4.1. In Rails 7.2.4, 8.0.5.2 and 8.1.4.1, an exception
raised in a view shows the generic "We're sorry" 500 page in development instead of Rails' debug page. Ruby 4.1's
error_highlight rejects the prism gem node that `ActionView::Template#spot` passes it. Rails main and both 8.x
stable branches already avoid it, but no release has the fix. We built a fix in error_highlight (queue item
[EH1](../../bench/upstream/pr-queue/items/EH1.md), Astra approve on `9ce0864c13`, nothing opened). Everything else
that fails only on 4.1 is known, already fixed on a stable branch, a warning, or a test asserting behaviour Ruby
now forbids. Nothing fails only under YJIT or ZJIT.

This round refreshes the November runs ([readiness](ruby-4.1-readiness.md), [Rails on master](ruby-master-rails.md))
a few days before 4.1.0 ships on 2026-12-25. The release-day work (4.1.0 build, lowrail-profile CI, census baseline,
census apps' suites) is in [ruby-4.1-switch](ruby-4.1-switch.md). The gem half of this round is in
[ruby-4.1-gems-2026-12](ruby-4.1-gems-2026-12.md).

## Breaks ranked by reach

| # | Break | Only on 4.1? | Reach | Fix or owner |
| ---: | --- | --- | --- | --- |
| 1 | Template errors show the generic 500 page instead of the debug page (Rails 7.2.4, 8.0.5.2, 8.1.4.1, development only). In the suites: 12 `TypeError: Exception is expected` errors in Action View's render tests, plus one Action Pack and one Railties test that check the debug page | yes (preview2 and master; passes on 4.0.10) | every app on released Rails; all 20 census apps (none runs a Rails with the fix) | Rails side: rails/rails#59034 on main, #60713 on 8-0-stable, also on 8-1-stable; unreleased; 7-2-stable not fixed. Ruby side: our EH1 in ruby/error_highlight, built and approved, not opened |
| 2 | Active Support 8.0.5.2 passes `quirks_mode` to json; json 3 rejects it (`ArgumentError: unknown keyword: quirks_mode`): a new 8.0.5.2 app fails its scaffold tests, `to_json`, `assets:precompile` and every page with JSON | no: on 4.0.10 a fresh `rails new` bundle gets json 3.3.2 through rubocop too. On 4.1 even a production-only bundle breaks, since the default json is 3.3.1 | apps on Rails 8.0.x; no census app runs a released 8.0 | known; fixed on 8-0-stable (`2786de26c6`), in no release. Workaround: `gem "json", "< 3"` (checked: a fresh 8.0.5.2 app passes its tests on master with json 2.21.2) |
| 3 | Active Model 8.0.5.2 alias-fallback warnings (`the fallback to Object for alias of 'send' … is deprecated`) and Active Support's `Time.rfc3339` redefinition warning | yes | apps on Rails 8.0; warnings only. They break 23 Railties tests that compare command output | Active Model fixed on 8-0-stable (rails/rails#60526), unreleased; rfc3339 silenced on 8-0-stable |
| 4 | Active Support `Notifications` with a Regexp subscriber (`Ractor::Error: can not copy …Registry`) | preview2 only | apps with Regexp subscribers | Ruby Bug #22267, fixed on master 2026-12-17, so 4.1.0 should have it. Recheck on the tag |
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
```

In an app, `<%= nil.upcase %>` in a view of a fresh 8.1.4.1 app returns the debug page on 4.0.10. On master it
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
  matched built-in nodes.
* **Limit:** when the bundle's prism gem numbers nodes differently from `Ruby::Prism`, Rails' own lookup can pick the
  wrong node. Astra saw `.to_s` highlighted for `1.to_s; nil.upcase` with prism 2.1.0 on master. EH1 brings back the
  page; only Rails' `Ruby::Prism` change makes the highlight exact.
* **Timing:** error_highlight is a default gem. EH1 reaches 4.1.0 only if it is merged and synced into ruby/ruby
  before 2026-12-25; otherwise a 4.1.x. A 7-2-stable backport of #59034 is the Rails-side alternative. Both need
  Thomas; nothing is opened.

## Pins and method

* **Rubies**, built here with `--enable-yjit --enable-zjit --disable-install-doc`
  ([build-rubies.sh](../../bench/upstream/ruby-4.1-compat-2026-12/rails/build-rubies.sh)):
  * master: `ruby 4.1.0dev (2026-12-22T10:40:41Z HEAD cfdfa07f78) +PRISM [x86_64-linux]` (json 3.3.1,
    error_highlight 0.7.3, RubyGems and Bundler 4.1.3).
  * preview2: `ruby 4.1.0dev (2026-12-08T01:42:29Z HEAD 30054fe83a) +PRISM [x86_64-linux]` (json 3.2.0, Bundler 4.1.1).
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
* **New apps:** `rails new` with 8.1.4.1 and 8.0.5.2 on each Ruby, then scaffold, `db:prepare`, `bin/rails test`,
  eager load plus JSON, `assets:precompile` and a request to the running server
  ([newapp.sh](../../bench/upstream/ruby-4.1-compat-2026-12/rails/newapp.sh)). 8.1.4.1 passes every step on all
  three Rubies; 8.0.5.2 fails from the tests on (break 2).
* **Comparison:** per test name and new warning lines, against the 4.0.10 run of the same tree and mode
  ([compare.rb](../../bench/upstream/ruby-4.1-compat-2026-12/rails/compare.rb)).
* **Raw runs:** every log, the comparisons, the lockfiles and per-run totals in
  [lowrail-data `90c7592`](https://github.com/thomasklemm/lowrail-data/blob/90c75922ed53215dff6e3af1c89fe3b64a5deb1d/bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-22.tar.xz)
  (`bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-22.tar.xz`, orb paths rewritten to `~/`).

## Same on all three Rubies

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
  pairs json 3.0.1 with Sprockets 4.2.2 (`unknown keyword: create_additions`) on every Ruby.

## After 4.1.0 is tagged

Rerun on v4.1.0, interpreter first: Action View, Action Pack and Railties on 8.1.4.1 and 8.0.5.2 (row 1), Active
Support on main (row 4, Bug #22267), the 8.0.5.2 new app (row 2), and Active Model and Action View on main (row 5).
Also check whether EH1 reached the release's bundled error_highlight.
