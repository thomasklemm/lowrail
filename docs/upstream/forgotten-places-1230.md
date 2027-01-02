# Sibling searches across 60 Rails fixes, 2026-12-30

FP1 and FP3–6 have reviewed patches on the fork. FP6 covers FP7. Hold FP2: `transmit` documents a hash and we found no ordinary channel sending bare false. No upstream action.

Ruby 4.1.0 (149c31e378), Rails main `d0b049e3135e607a48c359957869917320914601` and 8-1-stable `67d2846e2d02a9d0bf09859e521f1d8758626b08`. All three reproduce on both. From each checkout run `ruby --zjit -Iactivesupport/lib -Iactionview/lib -Iactionpack/lib -Iactivemodel/lib -Iactioncable/lib PATH` with a [probe](../../bench/upstream/forgotten-places-1230/). For 8.1 use the inline FP1 example, since callable value methods with predicates raise there independently.

## First 30: what breaks

* FP1: `options_from_collection_for_select([true, false], :itself, :to_s, ->(v) { !v })` marks neither option. Direct `false` selects No. `disabled: ->(v) { !v }` loses No too. Both flags use `extract_values_from_collection`, also through grouped collections. Radio buttons and checkboxes use the predicate directly. Ordinary grouped options don't call this helper.
* FP2: `def subscribed; transmit true; transmit false; end` in a channel. After `subscribe`, the frames contain `[true, false]` but `transmissions` returns `[true]`. On main, `stream_from "presence"` and `deliver_broadcast("presence", false)` also lose the message in the helper. This matters because direct `transmit` docs describe a hash, while the default stream handler forwards decoded JSON. An explicit null is also omitted; decide whether it belongs with false. `capture_broadcasts` maps decoded messages, and connection tests return frames directly. Don't infer a production delivery failure.
* FP3: `before_action :audit, only: :show, if: [:signed_in?].freeze` raises `FrozenError` in `Array#unshift`; so does `except:` with `unless:`. The same frozen array works without an action scope. Pass one mutable conditions array to `before_action :load_post, only: :show, if: conditions` and then `before_action :audit, if: conditions`: the Rack request to `index` returns `missed`, versus `audited` with a fresh second array. `AbstractController` inserts its filter into the shared array before Active Support sees it. Active Model adds its after-callback condition with `+`.

## Searches and exclusions

Used the first mainline commit on or after Sep 30 UTC (`3449d74a95`) through the main pin, including merged side commits regardless of author date. Screened non-merge subjects under the nine components' `lib` paths; excluded Thomas's fixes, docs, tests alone, one-offs, cache stores, component rendering and JSON integration requests. These are the 30 source fixes checked, grouped by mechanism. No Active Record round. Negative results mean no further ordinary caller established, not exhaustive coverage.

| Mistake | Rails commits | Neighbours checked |
| --- | --- | --- |
| Mutating borrowed inputs | e23a234f, fa82632a, a285b19c | Callback condition normalization (FP3), `Array(...).unshift`, `map!`, key and value transforms, clone signatures. `ReindexedAttributeSet#initialize_clone` still lacks keyword forwarding, but no public `clone(freeze:)` route established. |
| Losing values across helper boundaries | d0a717a7, 19ddefc1, 995b5795 | Selects, grouped selects, radio and checkbox helpers, channel captures, assertions and transmissions (FP1/2). Attachment alt reaches blob and remote-image views; caption treats blank separately. |
| Skipping delegation or context | 984ba8f3, 7582740a, c1f78e34, e8556d3d | New/edit paths and URLs, cable mount and test paths, date/time stubs and zone formats. `travel_to(Time.utc(2001)) { Time.new(in: "+03:00") }` uses the real clock on both. Excluded: time travel tests expressly pass any arguments through, including keyword-only `precision:`. Read 47315 and 60009 including the latter's inline discussion. |
| Invalid numeric assumptions | 1d503fab, db117e24, aaa2bb73 | Parity, comparison and range validation, integer/BigInteger limits and decimal conversion, scalar and reverse duration arithmetic. No second parity conversion or unambiguous remainder contract found. |
| Losing types or ordering | 4871d0ab, e44a482a, 0e0e122c, 455f5987, 885a5a1e, bd44cf4e | Nested argument and range deserialization, current vs completed cursors, enqueued/performed matcher order, delegated JSON, subclass wrapping, reset and serialization. Both JSON macros use the shared reader/writer. |
| Parsing and memoization | 2373c70e, 02a4809f, 6a43d4ec, 15d133cd | Host authorization already skips blank forwarded hosts. Compared MIME negotiation and response readers/writers, Journey symbol/star handling, Prism and line-based notes extractors. Both notes paths scrub. |
| Constructing paths | 47e2f212, aefdc2b0, 43483a11 | Rerun reporter and runner, scaffold API location, HTML redirects, route names and partial paths. Both redirect templates use the same resource helper. |
| Missing event data or failures | 20f9a0fc, d94ac99a | Service instrumentation and structured subscribers, pending uploads and mirror promises. No requirement found to aggregate parallel mirror errors like attachment uploads. |
| Markdown boundaries | 89f836c7, cb48a80a | Header/body cells share flattening. Checked links, adjacent spans and table pipe escaping. |

Searched GitHub across open and closed issues and PRs, plus recent commits on the affected files and public follow-ups by 55728. No open claim found at the check. This cannot exclude private work.

* FP1: `options_from_collection_for_select`, `extract_values_from_collection`, `collection_select`, `options_for_select false`, `filter_map`, kamipo's open select work. Read 60014 and closed 58859 (callable values), not boolean loss. Commit `bbbc861f71` says “Enable `Performance/MapCompact` cop”, following 42053. Its diff replaced `map … end.compact`; nothing indicated intentional false removal. Checked the other conversions there (names, classes, strings, coders, rows and rich text, not boolean option values) and current `filter_map` sites across frameworks. `script/ownership FP1` found no hits.
* FP2: `transmissions`, `Channel::TestCase`, `transmit false`, `deliver_broadcast`, `filter_map`, and the latter helper author's open work. Read 60120 and 60486. Open 59532 documents connection and socket changes, not payload filtering. No inference about identifiers, which use a different contract.
* FP3: `frozen array callbacks`, `_normalize_callback_option`, `before_action mutates`, `before_action unless`, references to 60030. Read 60030 and `b4cab6a854` (keep conditions unmodified), 38679 and 38798 (reuse of the outer options hash, not a shared nested array across separate hashes). Open 58749 adds ordering options but its diff does not touch normalization.

## FP1 verification

The public test failed without the patch: the No option lacked `selected`. On `c9ad5566f7adb3db05309883810f7d54c7ebb978`, Action View `bin/test` ran 3,475 tests, no failures or errors, one explicit Ruby 4.1 Ractor skip. The initial direct run failed the Herb child process at Bundler setup. Reran with a component Gemfile pointing at the checkout's Action View, Action Pack, Active Support, Active Model, Active Record and Railties plus minitest, minitest-mock, capybara and sqlite3. RuboCop 1.90 passed both files. No hosted Buildkite claim.

`options.rb` compared predicate and direct output on arrays, an array subclass and a duck enumerable, using symbol and Proc accessors, method_missing, frozen rows, string subclass, escaped text, nil, exceptions and a suspended fiber. Under ZJIT all 12 false mismatches in 60 comparisons disappeared; all other comparisons stayed equal. A mutating predicate saw the appended element on both. No new conversion, configuration or loading path. Both passes now call `map`; an extended collection saw `map, map` instead of `map, filter_map`. Private `filter_map` no longer raises. Exotic overrides returning a non-compactable object from `map` are outside the usual Enumerable contract. No guard added. Opus also checked relations, sets, custom iteration and mutation; Astra checked builder paths, escaping and the test on both libraries.

Flog 6.2 to 7.7 for the helper: a local and a separate compact call. RuboCop Metrics reported no offenses on either extracted method. Chaining `end.compact` triggers the same cop that introduced the bug. No performance claim.

## FP3 verification

With shared conditions the new test expected `["clean_up_tmp"]` but got `nil`. On `3f612bde383c3a535351876e4443988f0188367d` Action Pack passed 4,689 tests, 22,198 assertions, no skips, with the component bundle and memcached. RuboCop 1.90 passed both files. Flog stayed at 8.9. `callbacks.rb` changed `missed` to `audited` and both frozen failures to success. `conditions.rb` (also add `-Iactivejob/lib`) gave identical ZJIT traces for 96 unshared combinations including private conversion, an array subclass and Proc predicates. Opus separately compared 683 traces. No new branch, guard, configuration or loading path.

Action Pack's action and mailer delivery callbacks share this helper. Active Support maps conditions and duplicates before concatenating, Active Model builds new arrays and Active Job delegates. No other caller condition array write found in those four. The outer positional hash still changes as intended by 38798. `55cbb85fb7` put the action filter first to short-circuit predicates; even its parent mutated the array with `<<`. The patch preserves that evaluation order.

## Second 30: continue selectively

All seven below reproduced on both pins above. Run [reuse.rb](../../bench/upstream/forgotten-places-1230/reuse.rb) for FP4–9 and [cascade.rb](../../bench/upstream/forgotten-places-1230/cascade.rb) for FP10 from each Rails root. Hold FP8–9 because only frozen inputs failed, and FP10 because it requires an unusual exceptions app. Stopped after this round.

| Item | Trigger | What changed |
| --- | --- | --- |
| FP4 | `opts = { format: "%Y" }; 2.times { time_tag(Date.new(2024, 5, 2), opts) }` | `time_tag` deletes the format. The label changes from `2024` to `May 02, 2024`. Frozen options raise. |
| FP5 | `OPTIONS = { status: :see_other, notice: "Updated" }`; `redirect_to("/posts", OPTIONS)` in two requests | Both redirects are 303. Only the first sets the notice. Flash deletes named types and `:flash`. A status in the first hash and host permission in the second are also lost. |
| FP6 | `opts = { url: "/posts" }; posts.each { |post| form_for(post, opts) { ... } }` | For persisted IDs 1 and 2 both get `edit_post_1`; fresh options give `edit_post_2` on the second. `apply_form_for_options!` retains generated HTML defaults. Separately `form_for` deletes `:remote` even for a symbol. |
| FP7 | `html = { remote: true }; 2.times { form_with(url: "/posts", html: html) { ... } }` | With local forms by default the second loses `data-remote`. `html_options_for_form_with` deletes from `html` after merging it. Separate from FP6's top-level options. Lower priority than the documented `local:` path. |
| FP8 | `f.button("Remove", { formmethod: :delete }.freeze)` | `merge!` raises when rewriting the method to POST plus `_method`. Repeating with a mutable hash produced identical output. |
| FP9 | `f.fields_for(:comment, { namespace: "main" }.freeze) { ... }` | The builder writes builder, namespace and parent references into the caller's hash. Frozen input raises on the first write. |
| FP10 | `config.exceptions_app = Rack::CommonLogger.new(ActionDispatch::PublicExceptions.new(path), log)` | Without `404.html`, `ShowExceptions` replaces the `X-Cascade: pass` response without closing its body. Zero log lines versus one with the fixture page. A separate `Rack::BodyProxy` close flag confirmed false versus true. The default bare array alone needs no cleanup. |

| Mistake | Rails commits | Neighbours checked |
| --- | --- | --- |
| Mutating options | 57f6ca57, 26652273, 0b7a084b, 1b6c4a84 | Asset, date, form and tag helpers, redirect and flash, cookie and response options. FP4–9. |
| Frozen or empty values and encoding | 27e9db28, 0d63de66, 066c9458, 1916b47b, 591a5e67, 297578d5 | Number delimiters, blank highlights, boolean attributes, tag options, token lists and collection IDs. |
| Response and request state | 540bb50c, 2ec9f507, a36a7738, 5005fe59, b1775d5d, dbd26abf | Cache-Control overrides, route formats, MIME readers and Accept parsing, redirect fallbacks. |
| Conversion and job context | fc288487, ac9fe7b7, 0d441fe6, cd3b471e, 2bfcff31 | Date/time formats, argument key order, scheduled matchers, GlobalID and escaping exceptions. |
| Teardown and failure paths | 0b9c8a2a, 68f77d78, 1182cb4d, 13578a6a, 87c6264b | Cable unsubscribe, stream callbacks and adapter cleanup, Live buffers and discarded responses. FP10 is outside the router. |
| Missing or repeated inputs | 7f49d685, 65187249, 3d74269f, 7dd985c2 | Shared YAML, installer guards, sibling blob jobs and metadata parsers. Excluded deprecated PreviewImageJob. |

Searched open issues and PRs for the helper names, `mutate`, `frozen`, duplicate form IDs, reuse, `formmethod`, notice/hash, `X-Cascade`, `ShowExceptions`, close and `CommonLogger`. Checked open work by carlosdanielpohlod, yorzi, wtn and gmcgibbon. No matching public work found. 60463 touches `button` argument disambiguation, not method rewriting. 60453 covers policy headers; 58432 multipart; 48874 lint; 52290 CSRF; 57781 allocations. Recheck before building. No Active Record sweep.

## Second-round verification

**FP5 follow-up, January 2.** Keep [FP5](../../bench/upstream/pr-queue/items/FP5.md) held. The earlier 48 cases below missed
inherited host permissions and indirect references to response options. [Five narrower experiments](https://github.com/thomasklemm/lowrail-data/blob/da25158038eeabf1ace2965747931b2e5a9e6adf/bench/upstream/forgotten-places-1230/fp5-scope-20270102.tar.xz)
on [Rails main](https://github.com/rails/rails/commit/5c688a301dc374936f143d706cebf3620df30ff6) covered 4,240 request pairs each.
Copying only in Flash misses API controllers. Copying in instrumentation misses controllers using Redirecting alone.
Copying in both Flash and Redirecting for strings preserves the options in all 352 String pairs, but `redirect_to @post, options`
still loses the second notice. Both path-only variants distinguish `/posts/1` from the same URL with a scheme and host.

For a plain options hash and an independent destination, `redirect_to "/posts/1", **options` kept both notices and the
original keys on Ruby 4.0.10 and 4.1.0, even with frozen options. Keep URL inputs separate: a Proc returning `options`
or `params: options` can then include the notice in the query. These were isolated controller probes, not a suite run.

**FP5.** The second request failed on base with `OpenRedirectError`. Resetting the session between requests matters: `flash.clear` alone left the first notice in the session. Removing notice, the flash hash, status or host permission individually now fails the test. [redirects.rb](../../bench/upstream/forgotten-places-1230/redirects.rb) compared Base and API controllers under ZJIT: all 48 fresh responses or errors matched, including explicit false and a truthy hash default. Shared and frozen inputs matched fresh on the branch. Without `key?`, both controllers accepted an external redirect with no explicit permission. Only hash destinations need copying. API bypasses Flash. Instrumentation forwards, and back redirects delegate. `9dde7d8de0` already had destructive flash handling before the variable rename. The ownership hits concern status assignment order (60749), invalid or default codes (53056, 45393), docs (59728) and multi-step redirects (44976). None preserves shared options.

FP11 came from review, outside the selected fixes. In a controller, `OPTS = { location: "/posts/1", content_type: "text/plain" }` and `def index = head(:created, OPTS)` gave two 201 responses on both pins. Only the first had Location; the second was HTML. Held without a patch. An initial open search for head/location/mutate found no match.

**FP4.** On base the second label was `February 20, 2013` instead of `2013`. [dates.rb](../../bench/upstream/forgotten-places-1230/dates.rb) preserved all 60 first calls including block, text, missing translations and indifferent access. Every repeat on the branch matched its first call. `33cc36678b` added format extraction and a test, not a requirement to mutate inputs. DateTimeSelector copies inputs. The ownership hit 59199 changes distance conversion only. Copying drops singleton methods, so a custom `delete` on an individual hash is outside this comparison, as it is for redirects.

**FP6 and FP7.** The edit form kept `new_post` and lost `data-remote` on base. Restoring only `html.delete` failed the symbol pair in the same test. String and symbol records bypass model defaults, so the shared `form_with` read is necessary. `4997cc7f86` introduced that delete when delegating. `form_tag` already stringifies into a copy. The ownership hits concern closing a blockless form (44275) and tag attributes (52834). In [forms.rb](../../bench/upstream/forgotten-places-1230/forms.rb), 101 of 105 fresh renders matched. Four string or symbol cases with `Hash.new(true)` now use its default for `:remote`. A default proc that inserts values can write to the hash. Every repeat in the probe matched on the branch. Mutate `f.options[:html]` inside a model form block to change that form. Changing the caller's original hash mid-render no longer changes it. A custom HTML hash subclass can become a plain builder hash.

The [allocation run](https://github.com/thomasklemm/lowrail-data/blob/b010ebad570d7399f95e2c887d21e05cb41ac2ce/bench/upstream/forgotten-places-1230/fp6-d0812971-zjit.txt) used `ruby --zjit` with each tree's activesupport, activemodel, actionview and actionpack lib directories via `-I`, then `script/upstream-bench --worker objects bench/upstream/forgotten-places-1230/forms.rb` in base, head, base order. Both controls matched. One extra object per one-field `form_for` (edit, remote and symbol), none for `form_with`. No time claim.

Action Pack ran 4,689 tests without failures or skips. Each Action View branch ran 3,475 tests with one skip and no failures. RuboCop 1.90 passed the changed files. Flog: Flash 12.0 to 13.3, Redirecting 14.8 to 18.8, time_tag 10.7 to 11.9, form_for 28.5 to 29.9, apply_form_for_options! 17.5 to 18.3, html_options_for_form_with unchanged at 19.4. The increases cover input isolation, the hash-only destination check and explicit host permission. No new configuration or loading paths.
