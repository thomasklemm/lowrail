# Ruby 4.1.0 and the heavy census apps (2026-12-29)

**Every app here except Chatwoot runs on released Ruby 4.1.0 once some gems are updated or patched, but no committed
lockfile installs unchanged.** A frozen install fails for all twelve apps. Four need only a plain `bundle install`, two
of them with a new Ruby pin. Four need updates that are released, though Mastodon also has to drop a test runner. Three
need a gem fix that has no release yet: Discourse, Flow and Lago. Chatwoot is blocked by two gems.

With one lockfile on both Rubies, the suites give the same result on 4.1.0 as on 4.0.10 except in four apps. Only one
of the four causes is a Ruby bug, and it is already reported with an open fix. No difference depends on the JIT.

| App | Tests per mode | Real differences on 4.1.0 | Cause |
| --- | ---: | ---: | --- |
| Lago | 34,944 | 0 | |
| Discourse | 22,128 | 17 | app code: changes a frozen String |
| Sure | 14,236 | 2 | gem: Mocha before 4.0.0 |
| Flow | 9,714 | 1 | **Ruby bug**: `Time.iso8601` keeps second 60 |
| Mastodon | 7,748 | 0 | |
| rubygems.org | 6,005 | 0 | |
| Loomio | 3,660 | 0 | |
| CASA | 2,992 | 1 | test only |
| Lobsters | 927 | 0 | |
| Redprints | 50 | 0 | |
| Chatwoot | 11,270 | 0 | own lock can't run on 4.1.0; tested on Rails main with patched gems |
| PingCRM | no suite | 0 of 8 requests change SQL | |

This page completes the 4.1.0 round for the census apps. The [light apps](ruby-4.1-switch.md#release-410-baseline-2026-12-25)
matched on 2026-12-25 and the [gems](ruby-4.1-gems-2026-12.md) were checked with their own suites. Docuseal is checked
separately.

## Does the committed lockfile run on 4.1.0?

Each app is at its `script/corpus` pin, with its own Gemfile, lockfile and Rails version and none of our overlays. "Ruby
pin" is the `ruby` line in the Gemfile, which has to change in every app that has one. After that, a plain
`bundle install` lets Bundler replace gems whose release refuses 4.1; a frozen install (deployment, CI) refuses to.

| App | Frozen install of the committed lock | Smallest change that installs, boots and eager loads | Released? |
| --- | --- | --- | --- |
| CASA | fails: nokogiri, pg, google-protobuf binaries stop below 4.1 | Ruby pin, then `bundle install`; no gem changes version, the three build from source | yes |
| PingCRM | fails: nokogiri, pg, ffi binaries | the same, no gem changes version (its `~> 4.0` pin already allows 4.1) | yes |
| Redprints | fails: nokogiri, sqlite3, ffi binaries | no Ruby pin; `bundle install`, no gem changes version | yes |
| rubygems.org | fails: datadog 2.49.0 declares `ruby < 4.1` | Ruby pin, then `bundle install`, which moves datadog to 2.50.0 by itself | yes |
| Lobsters | fails: binaries; stackprof and commonmarker don't build | stackprof 0.2.28; commonmarker 2.10.1, which needs the Gemfile's `~> 2.6.3` widened | yes |
| Loomio | fails: binaries; cbor doesn't build | cose 1.4.0 with cbor 0.6.2.2 and webauthn 3.5.2; oga 3.5 with ruby-ll 2.2.0 | yes |
| Sure | fails on 4.0 too (Ruby 3.4 app) | for 4.0 already: faraday-retry, faraday-multipart, faraday-follow_redirects, i18n-tasks, rqrcode, rqrcode_core, unicode-emoji; for 4.1: cose 1.4.0 with cbor and webauthn, skylight 7, stackprof 0.2.28 | yes |
| Mastodon | fails: flatware-rspec declares `ruby < 4.1` | cose 1.4.0 with cbor and webauthn; drop flatware-rspec (a parallel test runner, test group only) | flatware: merged 2026-12-26, no release yet |
| Lago | fails: lago-expression declares `~> 4.0.2`, datadog 2.33.0 | datadog 2.50.0; lago-expression from our open getlago/lago-expression#91 | **lago-expression: no** |
| Discourse | fails: binaries; cbor, tiktoken_ruby and tokenizers don't build | cose 1.4.0 with cbor, tiktoken_ruby 0.0.18; tokenizers 0.6.4 with a newer magnus and rb-sys | **tokenizers: no** (0.7.0 builds but discourse_ai-tokenizers pins `~> 0.6.3`; its PR #12 allowing 0.7 is open since 2026-12-27) |
| Flow | fails: binaries; cbor and temporalio don't build | cose 1.4.0 with cbor and webauthn; temporalio built from its repository | **temporalio: no** (4.1 support requested in temporalio/sdk-ruby#741) |
| Chatwoot | fails on 4.0 too (Ruby 3.4 app) | see [Chatwoot's lock](#chatwoots-lock) | **cld3 and commonmarker 0.23: no** |

Every app except Chatwoot boots and eager loads on 4.1.0 in the test environment with these updates. For CASA,
PingCRM, Redprints and rubygems.org the plain `bundle install` result was booted as it stands. The booted copies of
the others also use newer nokogiri or sqlite3 releases with 4.1 binaries, which saves a source build.

Three gems still have no release that works on 4.1 (Flow, Lago, Discourse), and Chatwoot needs two more. Most of the rest
is binary gems: nokogiri 1.20.0 and other new releases ship 4.1 binaries, and older ones build from source once
Bundler may change the lock. cbor is the most common real break. Its 0.5 releases don't compile on 4.1, and
webauthn brings it into five apps through cose; cose 1.4.0 with cbor 0.6.2.2 fixes it.

### Chatwoot's lock

Chatwoot (`ae66c97983`, Rails 7.2.3.1, Ruby 3.4.4) can't move to 4.0 or 4.1 with gem updates alone. Two of its gems have
no fixed release:

| Gem | Problem | Release that fixes it |
| --- | --- | --- |
| cld3 3.7.0 | declares `ruby < 3.5.0` | **none** |
| commonmarker 0.23.12 | declares `ruby < 4.0` and doesn't compile on 4.1 | **none for 0.x**; 3.1.0 allows 4.1 but has a different API |
| ecma-re-validator 0.4.0 | declares `ruby < 4.0` | none, but json_schemer 2.5.0 no longer needs it |
| active_record_query_trace, faraday-mashify, sexp_processor, unicode-emoji | declare `ruby < 4.0` | 1.9, 1.0.3, 4.17.6, 4.3.0 |
| datadog 2.47.0 | declares `ruby < 4.1` | 2.50.0 |

Its develop branch still locks cld3 3.7.0, commonmarker 0.23.12 and ecma-re-validator 0.4.0, on Ruby 3.4.13.

## Does the suite behave the same?

Both Rubies ran the same lockfile, in interpreter, YJIT and ZJIT. Each table compares 4.1.0 with 4.0.10 in the same
mode. "Differ" counts tests whose outcome or exception class changed in the full run; "Real" counts those that also
differ when the test runs alone three times per mode on both Rubies.

### CASA

Commit `b584d2e6e6`. Its own lock (Rails 8.1.3.1) and Rails main `cf0325a832` give the same one difference.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real | Cause |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| own | interp, YJIT, ZJIT (each) | 2,992 | 0 | 1 | 1 | 1 | test only |
| Rails main | interp, YJIT, ZJIT (each) | 2,992 | 223 | 224 | 1 | 1 | test only |

`spec/config/parallel_coverage_spec.rb[1:1]` starts a child with `-rrspec/core`, which activates the default erb and
json before Bundler does. 4.1.0's defaults (erb 6.1.0, json 3.3.2) are newer than the lock's, so Bundler stops the
child. The app itself is not affected. The 223 shared failures come from Rails main (`FrozenError` in view specs and
`link_to` in `ImportsController`).

### Lobsters

Commit `366e211675`, with its own lock (Rails 8.1.3.1) and on Rails main `cf0325a832`.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| own | interp, YJIT, ZJIT (each) | 927 | 0 | 0 | 0 | 0 |
| Rails main | interp, YJIT, ZJIT (each) | 927 | 0 | 0 | 0 | 0 |

### Redprints

Commit `6080fc24fb`. The Rails main copy moves the CFP deadline that passed on 2026-12-14 to 2099
(`config/data/cfps.yml`). The own-lock copy keeps the original date and passes.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| own | interp, YJIT, ZJIT (each) | 50 | 0 | 0 | 0 | 0 |
| Rails main | interp, YJIT, ZJIT (each) | 50 | 3 | 3 | 0 | 0 |

The three shared failures are in `distribution_spec.rb` and `evaluations_spec.rb`.

### Loomio

Commit `407d4a8a21`, on Rails main `cf0325a832`. Its own lock boots and eager loads, but its suite was not run there.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Rails main | interp, YJIT, ZJIT (each) | 3,660 | 3 | 3 | 0 | 0 |

The shared failures are two `RecordsChannelTest` tests (`streams` is private on Rails main) and `TestDatabaseUrlTest`,
which expects its own database name.

### rubygems.org

Commit `f9a45754ea`, own lock (Rails 8.1.4.1), with OpenSearch 3.7.0 and memcached.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| own | interp, YJIT, ZJIT (each) | 6,005 | 2 | 2 | 0 | 0 |

The two shared errors are `PG::UndefinedParameter: there is no parameter $1`, in `RubygemTest` and `VersionTest`.

### PingCRM

Commit `22464f822d`. It has no usable suite, so its 8 census requests ran on Rails main `cf0325a832`, with an A/A
control on 4.0.10.

| Mode | Eager load on 4.1.0 | Requests | Objects per request, median (4.1.0 vs 4.0.10) | A/A median | SQL changed |
| --- | --- | ---: | ---: | ---: | ---: |
| interp | ok | 8 | −35.6 | +4.5 | 0 |
| YJIT | ok | 8 | −35.4 | +0.8 | 0 |
| ZJIT | ok | 8 | −56.6 | +0.3 | 0 |

### Flow

Commit `6a8b5fda61`, own lock (Rails 8.1.4), temporalio 1.10.0 built from its repository.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real | Cause |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| own | interp | 9,714 | 1 | 2 | 1 | 1 | **Ruby bug** |
| own | YJIT | 9,714 | 1 | 2 | 1 | 1 | **Ruby bug** |
| own | ZJIT | 9,714 | 1 | 3 | 2 | 1 | **Ruby bug**; the other is a random test |

`RunnerProtocolConformanceTest#test_the_timestamp_matcher_takes_only_the_canonical_UTC_form_of_a_real_instant` hits
[second 60](#ruby-bug-timeiso8601-keeps-second-60). `SchemaParityTest` fails on both Rubies.
`WorkspaceSignupTicketTest#test_what_it_carries_cannot_be_read_from_the_link` splits an encrypted token on `--`, which
the token's own base64 can contain. Out of 40,000 tokens per Ruby and mode, 11.6% to 12.0% break the split, on both
Rubies and in every mode, and each break is explained by the token's text. So its failures say nothing about Ruby.

### Sure

Commit `8d0d84de93`, own lock (Rails 8.1.3.1).

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real | Cause |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| own | interp, YJIT, ZJIT (each) | 14,236 | 5 | 7 | 2 | 2 | gem: Mocha, fixed in 4.0.0 |

Two `Provider::JevTest` tests stub `ENV` with Mocha 2.7.1. 4.1.0 no longer lets anyone set an instance variable on `ENV`
(Bug #22291, intended), so they raise `Ractor::IsolationError`. Mocha 4.0.0 (2026-12-24) works on 4.1.0 and
4.0.10; 2.7.1 and 3.1.0 fail on 4.1.0 ([script](../../bench/upstream/ruby-differential/repros/mocha_env_stubs.rb)).
I did not rerun Sure's suite with it. Only the tests are affected.

The five shared failures are not about 4.1.0. Four `SortedListTest` tests need a rubocop-ast newer than the locked
1.45.1, which knows neither 4.0 nor 4.1. The fifth expects a German date without its year and fails now that the date
falls in 2027.

### Mastodon

Commit `5ccbf0e488`, own lock (Rails 8.1.4) without flatware-rspec. System specs and the streaming, search and
JavaScript tags are excluded. Findings are only recorded: the project bans AI contributions.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| own | interp | 7,748 | 18 | 18 | 0 | 0 |
| own | YJIT | 7,748 | 18 | 18 | 0 | 0 |
| own | ZJIT | 7,748 | 19 | 18 | 1 | 0 |

The one difference is a failure on 4.0.10: `fabricators_spec.rb[20:1]` drew a duplicate random key. Of the 18 shared
failures, 14 are in `redis_configuration_spec.rb`; four are in the services that link collections to posts.

### Discourse

Commit `0f52471898`, own lock (Rails 8.1.4), tokenizers 0.6.4 patched for 4.1. Core suite without plugins.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real | Cause |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| own | interp | 22,128 | 193 | 210 | 17 | 17 | **app code** |
| own | YJIT | 22,128 | 193 | 210 | 17 | 17 | **app code** |
| own | ZJIT | 22,128 | 193 | 210 | 17 | 17 | **app code** |

All real differences are in `post_mover_spec.rb`: `FrozenError: can't modify frozen String: "new_topic"` (or
`"existing_topic"`). `Symbol#to_s` returns a frozen String on 4.1.0, as planned in Feature #22137, and
`PostMover#create_moderator_post_in_original_topic` calls `sub!` on it. The line runs only when posts move to a private
message, so **moving posts into a private message fails on 4.1.0**. 4.0.10 warns about it with `-W:deprecated`.
Changing `sub!` to an assignment with `sub` would fix it. Discourse main still has the line
(`app/models/post_mover.rb:714`).

Most shared failures come from this orb. Discourse needs libvips 8.18, which the orb lacks, so its image code was
**not tested on either Ruby**. 39 more tests need a multisite database that was not set up.

One of four ZJIT runs of the sixth part crashed on **4.0.10** with SIGSEGV and no Ruby crash report. Three retries
passed, so there is nothing to reduce. 4.1.0 ran every part without a crash.

### Lago

Commit `b0007bfe75`, own lock (Rails 8.1.4), ClickHouse 25.12, with lago-expression from our open pull request 91.
`spec/integration` is excluded.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| own | interp | 34,944 | 29 | 27 | 6 | 0 |
| own | YJIT | 34,944 | 25 | 25 | 4 | 0 |
| own | ZJIT | 34,944 | 29 | 27 | 4 | 0 |

None of the differences comes from Ruby:

* `credit_note_details_helper_spec.rb` accounts for 12 of the 14. Both Rubies fail a different random part of that file
  in each full run, and its tests pass alone on both. It checks the order of rows that Lago sorts by creation time and
  then by random UUID. Equal creation times would explain it; I did not confirm that.
* `matching_and_ignored_service_spec.rb[1:2:10:1]` fails at random on both Rubies even alone (5 of 9 times on 4.1.0, 4 of 9 on 4.0.10), because two
  filter values can come back in either order.
* `void_service_spec.rb[1:1:5:1:1]` failed only on 4.0.10, once in the full run and once in 9 runs alone. It draws a
  random HTTP code from 500 to 599, and 502 takes a different path.

The shared failures include missing Segment and `pdfcpu` setup in the orb.

### Chatwoot

Commit `ae66c97983`. No update makes its own lock work, so it ran on Rails main `cf0325a832` with cld3 removed and
commonmarker 0.23.12 [ported](../../bench/upstream/ruby-differential/overlays/commonmarker-0.23.12-typed-data.patch) to
4.1's C API. It boots and eager loads that way on both Rubies. This shows how its Ruby code behaves, not that Chatwoot
runs on 4.1.0 today.

| Lock | Mode | Tests | Fail on 4.0.10 | Fail on 4.1.0 | Differ | Real |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Rails main | interp | 11,270 | 327 | 327 | 0 | 0 |
| Rails main | YJIT | 11,270 | 325 | 327 | 2 | 0 |
| Rails main | ZJIT | 11,270 | 327 | 325 | 2 | 0 |

The differences are two tests in `working_hour_spec.rb`. `WorkingHour.today` takes the first matching row without an
order, so other rows in the table can win. The same two tests fail on both Rubies, in different modes, and pass alone
on both. Most of the shared failures come from Rails main, for example `undefined method '_find_all'` in the email
templates (159).

## What differs, and why

| Cause | App | What happens on 4.1.0 | State |
| --- | --- | --- | --- |
| Ruby bug | Flow | `Time.iso8601` keeps second 60 | Bug #21301 is open; the open pull request 20550 fixes it (checked) |
| Gem | Sure | Mocha before 4.0.0 cannot stub `ENV` | fixed in Mocha 4.0.0 |
| App code | Discourse | `PostMover` changes the frozen String from `Symbol#to_s` | not fixed on main; no open issue or pull request found |
| Test only | CASA | a child process loads newer default gems before Bundler | nothing to fix in Ruby |

### Ruby bug: Time.iso8601 keeps second 60

`Time.iso8601("2026-10-31T23:59:60Z")` equals midnight on 4.1.0 but still prints and reads as second 60. 4.0.10 rolls
the fields over. Only `Z` is affected: `+02:00` rolls over on both. All three modes behave the same.

| Call | 4.0.10 (time 0.4.2) | 4.1.0 (time 0.5.0) | 4.1.0 with the open fix |
| --- | --- | --- | --- |
| `Time.iso8601("2026-10-31T23:59:60Z")` | `2026-11-01T00:00:00Z` | `2026-10-31T23:59:60Z` | `2026-11-01T00:00:00Z` |
| `Time.new("2026-10-31T23:59:60Z")` | `2026-10-31T23:59:60Z` | `2026-10-31T23:59:60Z` | `2026-11-01T00:00:00Z` |
| `Time.utc(2026, 10, 31, 23, 59, 60)` | `2026-11-01T00:00:00Z` | `2026-11-01T00:00:00Z` | `2026-11-01T00:00:00Z` |

`Time.new(string)` always kept second 60. time 0.5.0 made `Time.iso8601` call it, which exposed the bug there: loading
4.0.10's `time.rb` on 4.1.0 brings the rollover back. The bug is reported as
[Bug #21301](https://bugs.ruby-lang.org/issues/21301), reopened for second 60. nbifrye's open pull request 20550,
"Normalize sec 60 in Time.new with UTC zone or timezone object", fixes it: 4.1.0 built with only its `time.c` change
passes [the repro](../../bench/upstream/ruby-differential/repros/time_iso8601_sec60.rb) (interpreter build). November's
related bug, keeping February 30, is fixed in 4.1.0.

## What is worth fixing upstream

Nothing was posted. These are candidates, not decisions:

| Where | What | State |
| --- | --- | --- |
| Discourse | assign the result of `sub` instead of calling `sub!` in `PostMover` | one line, no issue or pull request found; affects users |
| lago-expression | build on 4.1 | our open pull request 91 waits for review and a release |
| discourse_ai-tokenizers | allow tokenizers 0.7 | someone else's pull request 12 is open |
| temporalio | ship 4.1 binaries | requested in issue 741 |
| Ruby | second 60 in `Time.new` | someone else's pull request 20550 is open; our result could support it |
| CASA | clean load path in `parallel_coverage_spec.rb` | test only, low value |
| Chatwoot | replace cld3 and move to commonmarker 3 | app work; it still targets Ruby 3.4 |

flatware's cap is lifted on its main branch and waits for a release. Mastodon and Lobsters ban AI contributions, and
neither needs a fix.

## How it was run

* Ruby 4.1.0 is `149c31e378` and 4.0.10 is `a704b7cd95`, both source builds with YJIT and ZJIT. Every run recorded
  which JIT was on.
* Labels are `2026-12-29-ownlock-*` (the app's own lock plus the updates above) and `2026-12-29-heavy-*` (Rails main
  `cf0325a832` unless a section says otherwise), under
  [runs](../../bench/upstream/ruby-differential/runs). Each has per-test outcomes, `diffs.json` and `reruns.json`.
* Both Rubies used the same lockfile, seed 41231 and the same modes. Each difference ran alone three times per mode on
  both Rubies.
* Lago ran in 12 parts and Discourse in 8, split by spec file, because their full suites take hours. The parts are
  merged in the results.
* Mastodon's first 4.0.10 runs were suspended when `ffmpeg` used the terminal of the background run, so they were
  repeated. `script/ruby-differential` now gives tests no terminal. 4.1.0 suspends the same way when it has a terminal.
* Raw logs and the lockfile checks are in lowrail-data (see [data.tsv](../../data.tsv)):
  `bench/upstream/ruby-differential/runs/2026-12-29-heavy-raw/`.
