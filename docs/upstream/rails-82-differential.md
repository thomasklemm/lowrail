# Rails 8.2 differential: 8-1-stable vs main on generated inputs

## 2026-12-29: a multi-key cache hit becomes a write

**Two objects with the same `cache_key` can overwrite a hit.** On default Redis this started without a local
cache in [#57004](https://github.com/rails/rails/pull/57004). [#60918](https://github.com/rails/rails/pull/60918)
extended it to warm local hits and the deprecated `redis:` adapter.
F1 and F2 are fixed. No new rolling-deploy failure surfaced in the four November rounds.

### Reproduction and recommendation

The [two-card probe](../../bench/upstream/cmn1/shared_key.rb) writes `"html"` once per case, then calls
`fetch_multi` with two distinct Hash keys for the same card. A miss returns `["miss", "html"]` and writes
`"miss"` back to the server. Starting a local cache after the write is a cold read; the warm case reads first.

| Ruby 4.1.0, two cards | Default Redis | Redis via `redis:` | Memcached |
|---|---|---|---|
| Rails 8.1.4.1 and `79b357bd89` | Both hit | Both hit | Miss except warm |
| `5843a7b7f2` and `06ab372a7a` | Miss except warm | Both hit | Miss except warm |
| `72d77f63e4` and `f5cdb48510` | Miss in all cases | Miss in all cases | Miss in all cases |
| CMN1 rework | Both hit | Both hit | Both hit |

`5843a7b7f2` replaced the positional zip of names and values with a key-to-index Hash. Its last index wins.
`72d77f63e4` uses a key-to-name Hash. A String and Symbol also demonstrate the warm regression:

```ruby
require "active_support/all"
store = ActiveSupport::Cache::RedisCacheStore.new(url: "redis://127.0.0.1:6390/8")
store.with_local_cache do
  store.write("city", 42)
  p store.fetch_multi("city", :city) { :miss }
end
p store.read("city")
```

* On 8.1, November main and parent `06ab372a7a`, both names return 42. The backing store still holds 42.
  On [`72d77f63e4`](https://github.com/rails/rails/commit/72d77f63e4) and December main, the result is
  `{"city" => :miss, city: 42}` and the next read returns `:miss`. The parent/commit check used Redis.
  The three-tree run reproduces this on Redis, the deprecated `redis:` adapter and MemCacheStore.
* `Cache::Store` documents that `"city"` and `:city` address the same entry. `read_multi` promises a hash
  keyed by requested names. The new path indexes names by normalized key, so the last name wins. `fetch_multi`
  looks up the first name, sees no entry and writes the block result. Reversing the names reverses the miss.
  Cached `nil` and `false` also reproduce it. For objects sharing a `cache_key` but carrying different
  `cache_version`s, a real hit for the first version can disappear when the second version doesn't match.

| Store | Already affected | What #60918 changed |
| --- | --- | --- |
| Default Redis | Cold reads since `5843a7b7f2` (`redis-client`); four warm aliases also fail in November | Two or three warm aliases now fail |
| Redis via `redis:` | Neither cold nor warm in the two-name probe | Both now fail |
| MemCacheStore | Cold on 8.1 (the name map already exists at `226b845113`); four warm aliases also fail on 8.1 | Two or three warm aliases now fail |

Independent Opus review confirmed the regression. For the four-name boundary, append `["city"]` and
`Struct.new(:cache_key).new("city")` to the arguments above. #60918 aimed to populate LocalCache; neither
the commit nor the PR describes discarding hits. No issue or fix found searching Rails for `read_multi` and
`fetch_multi` with duplicate, normalized and same-key terms and checking later store changes. Open
[#59145](https://github.com/rails/rails/pull/59145) touches the same code but still indexes names by key.

**Reworked December 30:** [CMN1](../../bench/upstream/pr-queue/items/CMN1.md) fetches each normalized key once
and checks each distinct name's version. Two real misses still yield twice. Raw aliases within one call can still share a string.
Two instances of the same Active Record row compare equal as Hash keys. When their normalized keys match,
main checks the last instance's version. The original fork kept an earlier hit even when the last version missed.
Deleting the earlier result on any miss also failed: with versioning off, the keys include timestamps, so an
old record's miss could erase the current record's hit and overwrite its content. Even keeping the last instance
per name and key returned old content for `read_multi(current, old, old.cache_key)` with both entries cached.
The coordinator accepted that difference: the result Hash cannot distinguish those records and main already
returns the old content without the third argument. The
[SQLite probe](../../bench/upstream/cmn1/versions.rb) covers both version orders, versioning off and mixed aliases.
A separate expiry check advanced the clock between two reads of one key.

**Framework caller:** [Action View's collection cache](../../bench/upstream/cmn1/collection.rb) renders a real
`_card.html.erb` containing `<%= card.title %>`. After caching `Second`, main renders `FirstSecond` and then
`First` for the second card alone on Redis and Memcached. Redis 8.1.4.1 and the fix render `SecondSecond` and
then `Second`. Memcached 8.1.4.1 already fails without LocalCache. [Other stores and methods](../../bench/upstream/cmn1/neighbors.rb)
showed no other instance on main. Redis 8.1.4.1 can retain a local hit after `delete_multi` even with a single
name; main already clears it.

**Boundary:** [probe.rb buffer](../../bench/upstream/cmn1/probe.rb) deliberately changes an earlier key from the
next object's `cache_key`. Without `String.new`, both unnamespaced Redis adapters return `[7, 7]` rather than
main's `[3, 7]`, as Redis did in 8.1.4.1. Memcached already copies keys. No ordinary caller found that needs
a copy of every Redis key. `probe.rb fixed` checks stable keys, versions, cached nil and false, and real misses.

### December 30: editing a raw result changes the next local read

[CRM1](../../bench/upstream/pr-queue/items/CRM1.md) is independent of CMN1. Write `"7"` with `raw: true`,
enter `with_local_cache`, then append `"x"` to a raw `read_multi` or `fetch_multi` hit. The next local read
returns `"7"` on 8.1.4.1 and parent `06ab372a7a`, `"7x"` on `72d77f63e4` and main. The remote value stays
`"7"`. A single read before the multi read already caused sharing on 8.1. The fork copies raw multi hits,
warm or cold, but leaves single reads alone. [Probe](../../bench/upstream/crm1/probe.rb) on Ruby 4.1.0,
Redis and Memcached. Both branches are held. Neither has an identified app caller.

### What changed since November

The comparison below uses November **main** on today's Ruby as a control. The tables further down are historical.

| Surface | December result and attribution |
| --- | --- |
| F1 and F2 | Both merged (`2750d65efd`, `2b4a97089a`). `{ q: [[]], page: 2 }.to_query` is `"page=2"`, `[1, [[]], 2]` no longer inserts `&&`, and an empty Array alone still gives the bare key. With a host, `post_url("")`, `post_url([])` and the empty record parameter again produce `http://www.example.com/posts/`. Of 4,580 positional calls, 550 changed from November; the 16 remaining differences from stable involve booleans, as before. Named helper error wording also follows the fallback. |
| Forms | `87f14c57fd` deliberately routes `button_to` through `form_tag`: charset, attribute order, method override and multipart handling. `9ee14c9c14` explicitly looks up `value: false` under `false` (21); testing presence after `to_s` also makes an empty Array label read `[]` (1976, undocumented edge). Only those two labels and their normalized copies differed from November after freezing the form clock. The original archive includes `time_select` defaults that sampled different seconds. |
| Time and durations | `6b2c1939d2` advances through Lord Howe's gap by 30 minutes rather than an hour. `354c0caf69`/`9ade263e50` carry fractions into smaller units, including the formerly unparseable `P-1.5DT7M`. Stable picked up both that fix and plain decimal output (`7c3e587376`, `2f6d3a2c8f`), so the PG interval spelling and related dirty-tracking difference disappeared. |
| SQL | `be6b5afb54` replaces tuple ORs with row lists on SQLite and MySQL; `8d6b63b0cd` changes grouping on all three visitors. At `b38d1c5375` the limited-ID query drops unused joins. Replayed 887 and 1942 on its parent and commit: ambiguous `title` now fails later in 887, and 1942 returns `[]` with no matching IDs. Case 1801 still fails on `author.body`, with different SQL. No changed pair of successful SQLite row sets. |
| Types and records | `f3e71c104c` deliberately sends PG money through Decimal for scale rounding. It also coerces unsupported nonnumeric inputs (even a Date can become its leading year); the CHANGELOG only promises numeric casting. `1b299d2fa2` inspects invalid enum values. First-parent bisection: indexed attributes (`1f32b09101`) change which invalid field raises first in four saves; preserving user assignments on new-record dup (`9a459811cf`) removes three `published_at` discrepancies with nine-digit fractions. Neither changed a valid save into a failure. |
| Active Job | Four decoded jobs per full configuration differ only in symbol key order. `ac9fe7b775` intentionally restores it from the serialized list. Same wire JSON, including scheduled jobs. |
| Older findings | Tag changes, `mb_chars` removal, Infinity formatting, ASCII encoding and frozen-string differences (also visible when casting zoned times to strings), empty tuple SQL, join aliases, dynamic segment removal, extra zones, multiple-select `form`, PG integer arrays, ImmutableString mutation detection, schema order, NaN duplicate equality and the boolean URL edge still show up. The old `Date`/NaN exception is gone with date 3.7.1 ([ruby/date#199](https://github.com/ruby/date/pull/199)); `changed?` returns true on both. |
| D1 and Cable | Dalli 4.3.3 still logs five IO timeouts for five misses on main, none on either stable control; both reread the values. Upgrade Dalli as requested on closed [#59637](https://github.com/rails/rails/pull/59637). With 4.3.10, `write_multi` returns a Hash on stable, nil in November and true now (`72d77f63e4` uses success to populate LocalCache). The stale `ConnectionStub` reference remains in `Channel::TestCase`. |

### Cross-version reads and new generators

The old `cmpx.rb` skipped a difference whenever the cross-read equalled the writer's own read. That hid
writer-dependent results. It now compares **each reader with itself** across both writers and includes keys
missing from the stable self-read. Across 1,055,848 round 3 and 196,512 round 4 result lines, the only cross
differences were already visible in November's decode rows: record attribute order in caches and Marshal
messages (`61480bf2d1`), and `constant_period` in JSON zone hashes (`fbaf5cd9d0`). These are observable,
not unreadable payloads. No cross difference in jobs, cookies, sessions, encryption scenarios, storage responses,
Cable or Turbo. The historical “no cross-version difference” below used the narrower comparator.

Reviewed the 2,165-commit range `6c23cb8f2a..71e53a6a1e`, filtering library changes for public rewrites.
[rewrites.rb](../../fixtures/corpus/rails-82-diff/rewrites.rb) adds 656 cases per tree, including the cache
matrix above. Loaded batches now sort and bound aliased cursors correctly (`43047306d4`); physical cursors
agree even with a reversed Ruby reader, mixed directions and tied values. Action Text list numbering agrees
across nesting, comments and non-list siblings (`d217b47493`); only `<pre>` separation changes (`bc9acab7ba`).
`Hash#extract!` (`1bc5b64704`) agrees for frozen and indifferent hashes and overridden `delete`. The new UTC
fraction path (`610fa0f2c7`) agrees with November. Stable's older `sec: nil` error with zero fractions differs
since `08ccbcbfbf`. Both main pins use Ruby's own `Time.rfc3339` (`3eaad306ea`): UTC flags, rejection of
`+24:00` and error wording differ from stable. Ruby 4.1 doesn't exercise Rails' fallback parser.

### Replaying the run

Ruby 4.1.0 `149c31e378`, stable `db792e9640`, main `71e53a6a1e`, control `6c23cb8f2a`. The
[raw archive](https://github.com/thomasklemm/lowrail-data/blob/df1b31b63114d1c9be536d4b9d6efab0fdf1d565/bench/upstream/rails_82_diff/2026-12-29-71e53a6a1e.tar.xz)
holds Gemfiles and locks, all new probe outputs, differing rows on every side, PG probes and Dalli control.
`runs.tsv` gives path, full line count, retained lines and full output SHA-256; compared in sequence with
matching case IDs before dropping equal lines. No writer databases, cookies or keys needed for replay.

* Use the archived bundles with sibling Rails trees `81`, `main`, `nov` two levels above each Gemfile.
  Shared versions include rack 3.2.9, pg 1.7.1, mysql2 0.5.7, sqlite3 2.10.2 and Nokogiri 1.20.0.
  Stable requires Marcel 1.x and main requires 2.x. Only in the disposable stable gemspec, change the Marcel
  requirement to `~> 2.0` for the aligned 2.1.0 run. All 1,736 Active Storage reads per writer matched again
  with an unmodified stable reader on Marcel 1.2.1.
* Run `bundle exec ruby` with `harness.rb`, `harness2.rb` and `round3/sp.rb` and an output path on each tree
  (449,601, 1,023,415 and 83,517 lines); capture stdout for the positional, PG and rewrite probes. Default seeds
  and sizes. For the stable/main matrix, put both rounds' scripts together as the drivers expect, point the
  working directory and Ruby at the above bundles and runtime, and run `all.sh` and `all4.sh` with disposable
  Redis 8 on 6390 and memcached on 11290. **The round 4 driver flushes both servers.**
* This samples the harness's serialized results, including its existing truncation and exception formatting.
  No live PostgreSQL or MySQL execution, no new association or `limits_per_record` sweep, no claim about
  other adapters, concurrent cache writes, or all public changes. See [associations](rails-82-associations.md).

## November 4, 2026: round 1

Rails main ships as 8.2 soon. Associations against real databases: [rails-82-associations](rails-82-associations.md) (2026-12-26). This round runs the same generated inputs through 8-1-stable and main and diffs every
output and exception, to find behaviour changes nobody meant to make before they reach users.

**Result.** About 450,000 cases per side; 26 functions differ. Every difference traces to a commit. Two are
accidents and get a fix each (F1, F2; fork branches, patches below, not opened). The rest are intended: most
are in a CHANGELOG, and six are undocumented but harmless (encodings, frozen strings, a valid `WHERE (1=0)` instead
of invalid SQL, error messages). I don't think any of them needs a CHANGELOG note.

## Pins and method

* **Rails:** 8-1-stable `6e09124217` (v8.1.4.1) and main `6c23cb8f2a` (2026-11-04), fixes on main `8b06b0eb98`.
  Merge base `8ae3d84277`.
* **Ruby:** 4.0.9. Both lockfiles aligned on the gems that could change outputs (rack 3.2.8, uri 1.1.2, nokogiri
  1.19.7, concurrent-ruby 1.3.8, sqlite3 2.10.2; i18n, tzinfo, json, rails-html-sanitizer, erubi already equal).
* **Harness:** [fixtures/corpus/rails-82-diff/harness.rb](../../fixtures/corpus/rails-82-diff/harness.rb). Inputs
  are generated with core Ruby only, from seed `20261104` with N = 2000, before Rails loads, so both sides get
  identical inputs. Each case prints its result or exception class and message; Strings carry encoding and
  frozenness, SafeBuffers their `html_safe?`. Surfaces:
  * inflections and String extensions (43 functions over about 2,100 words);
  * number helpers (Active Support and Action View, 40 option sets), phone numbers;
  * Duration building, arithmetic and ISO 8601 parsing; TimeWithZone formatting, `change`, `advance`, edges,
    comparisons and parsing in 10 zones (DST gaps and overlaps, Lord Howe, Chatham, Apia); `distance_of_time_in_words`;
  * `to_query`/`to_param` on nested Hashes and Arrays, with a Rack round trip;
  * JSON encoding (escaping on and off, time precision, non-standard time format) and decoding;
  * ERB escaping, SafeBuffer operations, the text and sanitize helpers, the tag builder, `content_tag`, `tag`,
    `class_names`/`token_list`, form tags;
  * `url_for`, named helpers and recognition on a route set with nested resources, constraints, globs, optional
    scopes and a redirect;
  * Active Record SQL for 2,000 chains of `where`/`not`/`or`/`order`/`joins`/`includes`/`group`/`in_order_of`/
    tuples, plus Arel predicates, sanitizing and quoting.
* **Comparison:** `cmp.rb` and `split.rb` group differences by function; `bisect/run.sh` runs one check file per
  `git bisect run` against main's bundle with the bisected worktree's `lib` directories.
* **Extra probe:** [url_helpers_positional.rb](../../fixtures/corpus/rails-82-diff/url_helpers_positional.rb),
  4,580 positional URL helper calls with `default_url_options[:host]` set, which the main harness doesn't cover.

## Differences

| Surface | Difference (8.1 → main) | Commit | Class | Action |
| --- | --- | --- | --- | --- |
| `Hash#to_query`, `Array#to_query`, `url_for` extras | Empty nested collections no longer add `a[][]`; but a value that holds only empty collections now adds an empty pair: `{ q: [[]], page: 2 }.to_query` is `"&page=2"`, `url_for(…, q: [[]])` gives `"/search?&page=2"`, `{ a: [1, [[]], 2] }` gives `&&` | #57500 (`68160c4417`) skipped elements with an empty query; #57677 (`208fa7c015`) replaced that with a type check, which brought the empty pairs back for nested values | Intended (both no CHANGELOG); **the `&`/`&&` is an accident** | **F1** below |
| Positional URL helpers with `default_url_options` (host etc.) | `post_url(post)` with a blank `to_param` (`""`, `[]`) returned `"http://…/posts/"`; now raises `UrlGenerationError`. Hits mailers and serializers that set a host. | #59479 (`8e36346c17`) keeps the optimized helpers with such defaults; their blank-argument check raises where the general path generated the URL | **Accident** | **F2** below |
| Tag helpers | Nested Hash options render as dasherized attributes (`hx: { post: … }` → `hx-post`, value JSON-encoded and escaped); `hidden: "until-found"` renders as is; more boolean attributes (`open`, `shadowroot*`); blank-after-`to_s` attribute names skipped | `b3dcad2f50`, `242f0c8248`, `a4de7e6fc7`, `99a3247ebc` | Intended, in Action View CHANGELOG | None. Escaping checked by hand with quotes, `<`, `&` in keys and values. |
| `String#mb_chars` | Removed | `76f770fd05` | Intended, in CHANGELOG (deprecated in 8.1) | None |
| Number helpers, `Float::INFINITY` | `number_to_delimited` → `"Infinity"` instead of `"In,fin,ity"`; `significant: true` returns `"Inf"` instead of raising `FloatDomainError` | `150e4c0443`, `a9a6bc9505` | Intended, in CHANGELOG | None |
| Number helpers, encoding | Results are UTF-8, were US-ASCII | `2ecce1b3b9` | Intended (refactor), undocumented | None: ASCII-only either way, compares and concatenates the same |
| `TimeWithZone#to_s` | Result is US-ASCII, was UTF-8 | `f91c1e35ee` | Intended (refactor), undocumented | None, same reason |
| `TimeZone#name`, route verbs | Frozen Strings | `26e78a20db` (TimeZone shareable for Ractors), Journey verb matchers (`e04d378447`, likely; not bisected) | Intended, undocumented | None; only code that mutates a zone name or verb in place would notice |
| `Symbol#to_param` | Returns the frozen `Symbol#name` | `ed3f4eafe6` | Intended, in CHANGELOG | None |
| `where([:a, :b] => [])` | `WHERE (1=0)` instead of `WHERE ()` (invalid SQL on 8.1) | `cf9c0879ca` | Intended fix, undocumented | None; 8.1 raised at query time |
| `includes` + `left_joins` of the same associations | Join order and aliases change (`authors` instead of `authors_posts`) | `48f3e61a41` (#54181), `b0ded066af` (#44922) | Intended, in CHANGELOG | None |
| `UrlGenerationError` messages | "missing required keys" instead of "possible unmatched constraints"; the `[:controller]` hint is gone | optimized URL helper PRs #59350, #59474 and the dynamic-segment removal | Intended, message only | None |
| `get ":controller(/:action(/:id))"` | Raises `ArgumentError` | `92d809905b` | Intended, in CHANGELOG | Harness route removed |

No difference in inflections, Duration, TimeWithZone arithmetic, DST handling, parsing, JSON, ERB escaping,
SafeBuffer, the text helpers, Arel predicates, sanitizing or quoting.

**Left as is:** with default URL options, `post_path(true)` and `post_path(false)` raise `NoMethodError` on main
(8.1: `"/posts/true"`, `UrlGenerationError`). That is what both versions already do without default URL options;
F2 doesn't change it.

## F1: to_query skips nested values that serialize to an empty query

* **Change:** in `Array#to_query` and `Hash#to_query`, keep the type check and also drop an element whose query
  string is `""` (+4/−2), plus two tests. Fork branch
  [`thomasklemm/to-query-skip-empty-nested`](https://github.com/thomasklemm/rails/tree/thomasklemm/to-query-skip-empty-nested)
  @ `2750d65efd` on main `8b06b0eb98`
  ([patch](../../fixtures/corpus/rails-82-diff/patches/f1-to-query-skip-empty-nested.patch)).
* **Type check kept** (Sol: not redundant). An empty Array as a whole still serializes to the bare key:
  `[].to_query("a")` is `"a%5B%5D"` on 8.1 and with the fix. (Sol's note expected `"a%5B%5D="`; the source has
  `nil.to_query(prefix)`, which adds no `=`.) `{ a: [] }.to_query` stays `""`.
* **Tests:** `test_nested_values_with_an_empty_query_are_skipped` fails without the change. The second,
  `test_nil_false_and_blank_values_in_arrays_are_kept`, asserts the exact string for
  `{ a: [nil, false, "", [[]]], b: 1 }` (`"a%5B%5D&a%5B%5D=false&a%5B%5D=&b=1"`), so a fix that drops every blank
  value fails it (that variant returns `"b=1"`). Hash values `nil`/`false`/`""` were already covered by
  `test_nested_empty_hash`. 18 runs pass; the Object, Hash and Array core-extension tests and the URL/routing/request
  tests in Action Pack pass. Harness rerun: 0 outputs with a stray `&`, against 34 on main and 205 on 8.1.
* **Upstream search:** no open PR or issue on `to_query` or empty nested values; #57500 and #57677 are merged.

> **Skip nested values that serialize to an empty query in to_query**
>
> #57677 changed `Array#to_query` to skip empty Hash and Array elements by their type, instead of skipping any element whose query string is empty, as #57500 did. An element that is not empty itself but only holds empty collections still serializes to an empty string, so it adds an empty pair again, and `Hash#to_query` keeps such values too. `{ q: [[]], page: 2 }.to_query` returns `"&page=2"`, and since `url_for` passes extra options through it, such a parameter produces `/search?&page=2`.
>
> This keeps the type check and also skips a value whose query string is empty, in both methods. Dropping such fragments prevents stray separators and keeps every non-empty parameter. One test covers an Array and a Hash that hold only empty collections, and another checks that `nil`, `false` and empty strings inside an Array are still kept.

## F2: URL helpers keep generating empty arguments with default URL options

* **Change:** in the optimized helper's `call`, fall back to the general path when `optimized_helper` returns `nil`
  and default URL options apply (`|| default_url_options?(t)`, +3/−3 with the comment), plus a boundary test and
  two calls in the existing comparison test. Fork branch
  [`thomasklemm/optimized-url-helpers-blank-arguments`](https://github.com/thomasklemm/rails/tree/thomasklemm/optimized-url-helpers-blank-arguments)
  @ `2b4a97089a` on main `8b06b0eb98`
  ([patch](../../fixtures/corpus/rails-82-diff/patches/f2-url-helpers-blank-arguments.patch)).
* **What `default_url_options?(t)` is** (added by #59479, `route_set.rb:312`): true when the route set's
  `default_url_options` or the receiver's `default_url_options` is non-empty, which is "default URL options apply".
  Two `empty?` checks and a `respond_to?`; the same call already guards the optimized path for routes whose options
  aren't optimizable. The new use sits inside `if path.nil?`, after `optimized_helper` gave up and only before the
  error is raised, so every URL the optimized helper builds is unchanged; only the error path differs.
* **Tests:** the comparison test ("default URL options that do not shape the path generate the same URL as the
  general path") gets `article_path("")` and `article_url(record)` with an empty `to_param`, and fails without the
  change. New boundary test: without default URL options, `product_path("")` still raises with the "missing
  required keys" message. A wrong fix that always returns `super` when the path is `nil` fails it, and fails the
  existing `product_path(nil)` message test. routing_test 359 runs pass; with the other URL and routing files,
  783 runs.
* **Upstream search:** no open PR or issue; #59479 is merged (by amatsuda, 2026-10-31).

> **Generate URLs for empty arguments with default URL options as before**
>
> Since #59479, the optimized URL helpers also run when the default URL options only set reserved options such as `:host`. For an empty-string argument or a record whose `to_param` is empty, the optimized helper raises `UrlGenerationError`, while the general path, which these helpers used before, generates the URL. So with `default_url_options[:host]` set, as in a mailer, `post_url(post)` for a post whose `to_param` is `""` now raises instead of returning `http://example.com/posts/`.
>
> This falls back to the general path when the optimized helper can't build the path and default URL options apply, as it already does when options are passed. The fallback runs only after the optimized helper gave up, so every URL it builds stays the same, and `true`, `false` and `nil` arguments behave as they do without default URL options. A new test checks that without default URL options an empty argument still raises.

## Review status

Both fixes follow "Correctness fixes: readable first": one condition or one line each, in the shape of the
surrounding code, no measurements. Sol (from the patches and this doc): both "open with nits"; the nits are applied above. F2 opened as
[rails/rails#59625](https://github.com/rails/rails/pull/59625) on 2026-11-04 (head `2b4a97089a`). F1 opened as a draft,
[rails/rails#59626](https://github.com/rails/rails/pull/59626) (head `2750d65efd`) and marked ready for review once a slot
freed up: GitHub caps users without write access at 15 open PRs per repository, which is why the creates returned 404.

## Round 2: view helpers, type casting, SQL on three visitors, recognition (2026-11-04)

**Result.** About 1,020,000 cases per side, same pins and lockfiles as round 1. No new accidents. Every difference
traces to a commit that is either in a CHANGELOG or a deliberate, harmless fix; nothing here needs a fix or a
CHANGELOG note.

### Method

* **Harness:** [harness2.rb](../../fixtures/corpus/rails-82-diff/harness2.rb), on top of round 1's generators (same
  seed, then the same random stream continues), still generated before Rails loads. Classifiers:
  `formclass.rb` (which options explain a form difference) and `sqlclass.rb` (which relation ops explain a SQL
  difference).
* **View (177,000 cases):**
  * the form builder on an Active Model object with generated values: text, number, hidden, password, email,
    date, datetime-local and time fields, text area, check box, radio button, label, select, multiple select,
    `collection_select`, `grouped_collection_select`, `collection_check_boxes`, `collection_radio_buttons`,
    `options_for_select`, `grouped_options_for_select`, `select_tag`, `fields`, the date/time selects,
    `time_zone_select`, submit and button. Generated attribute hashes and select options (`include_blank`,
    `prompt`, `selected`, `disabled`, `multiple`, `include_hidden`) and choice shapes;
  * the text helpers (`pluralize`, `truncate`, `simple_format`, `highlight`, `excerpt`, `word_wrap`), sanitizing
    (`sanitize` with tag and attribute lists, `strip_tags`, `strip_links`, `sanitize_css`), number helpers,
    `distance_of_time_in_words` and `time_tag` in four zones, and tag/link/mail/phone helpers, over generated HTML
    with scripts, event handlers, `javascript:` and `data:` URLs.
  * Every HTML result is compared exactly and after normalisation (parsed with Nokogiri's HTML5 parser,
    attributes sorted), so attribute-order changes are reported separately.
* **Types (765,000 cases):** 36 types (all built-in Active Model types, limit/precision/scale variants, JSON,
  `DecimalWithoutScale`, `UnsignedInteger`, and 15 PostgreSQL OID types) × 2,000 generated input pairs (blank and
  boolean-like strings, integer boundaries, floats with NaN/Infinity, BigDecimals, date and time strings across DST
  edges, Dates, TimeWithZones in 10 zones, JSON, PG literals, ranges, binary): `cast`, `serialize`, `deserialize`,
  `serializable?`, `changed?` and `changed_in_place?`, under four `Time.zone` values, plus dirty tracking on an
  Active Model object with one attribute of each type. Targeted extras: Decimal with 9 precision/scale pairs,
  BigInteger/Integer(limit: 8)/Float on numeric strings, 2,018 UUID spellings, Serialized with String and
  ImmutableString subtypes, and a SQLite Active Record model (new, assign, save, reload, changes, dup, clone,
  `serializable_hash`, `where`) with time-zone-aware attributes.
* **SQL (2,000 relation chains):** round 1's ops plus `merge`, `or`/`and` with another relation, `from` a subquery,
  `matches`, endless ranges, subquery `IN`, optimizer hints, `reverse_order`, `lock` and `with`. Each chain rendered
  by SQLite, by an unconnected PostgreSQL adapter and by an unconnected Mysql2 adapter (string quoting stubbed with
  the same pure function on both sides, server versions fixed), and its rows read from a seeded SQLite database.
* **Recognition (59,000 cases):** a route set with concerns, shallow nesting, namespaces, a `module:`/`path:` scope,
  constraints, an optional segment, a glob, an optional locale scope, a singular resource, `path_names` and a
  redirect. 8,000 paths (round 1's random ones plus paths built from the route patterns with random, partly
  percent-encoded segments and format suffixes) × five verbs: `recognize_path`, then `path_for`, `url_for` and
  the route's named helper with the recognized params. 4,812 paths are recognized.

### Differences

| Surface | Difference (8.1 → main) | Commit | Class | Action |
| --- | --- | --- | --- | --- |
| Form builder, tag options | Same attribute changes as round 1 (nested Hash attributes dasherized, `hidden` values, `open`, blank names); 13,700 of 13,869 form differences. No attribute-order-only difference anywhere. | round 1 rows | Intended, in CHANGELOG | None |
| `time_zone_select` | New zones in the list: `Pacific Time (Canada)`, `Alberta`, `Northwest Territories`, `Manitoba` | `38c63e2013` and the Manitoba/NWT commits | Intended, in CHANGELOG | None |
| Multiple `select` with `form:` | The hidden companion field carries the same `form` attribute (`<input name="person[role][]" type="hidden" value="" form="f">`), so clearing every option is submitted when the select lives outside its form | `7fae0020ff` | Intended fix, undocumented | None |
| PG integer arrays, `serialize` | The returned `Data` carries a typed element encoder; encoded text identical for every input tried | `ce948ef38f` | Intended, in CHANGELOG | None |
| PG integer arrays, `deserialize` | An empty element (`"{1,}"`, `"{ }"`, `"{\"\"}"`) decodes to `0` instead of `nil`; `cast` unchanged | `ce948ef38f` (C decoder) | Intended; edge undocumented | None: PostgreSQL never returns empty elements for an integer array, so only hand-written literals passed to `deserialize` see it |
| PG interval, `serialize`; dirty tracking | `"PT0.0000001S"` instead of `"PT1.0e-07S"`; an interval attribute assigned such a value no longer looks changed on reassignment | `58b8fb7050` | Intended, in CHANGELOG | None |
| `Serialized` with an ImmutableString subtype | Mutating the deserialized String in place is now detected by `changed_in_place?` | `8e9b18a24f` | Intended fix, undocumented | None |
| Active Record `attributes` after assigning and saving | Schema order instead of assignment order | `61480bf2d1` (main's lazy attribute set) | Intended | None |
| `dup` of a new record | `dup.attributes == record.attributes` is false when a value is a BigDecimal `NaN`: the duplicate gets its own copy, and `NaN` never equals another `NaN`; every other value compares equal | lazy attribute set commits | Intended, harmless | None |
| Enum, invalid value | The `ArgumentError` lists the valid values | `fcf4393f04` | Intended, in CHANGELOG | None |
| SQL (all three visitors) and SQLite rows | Only round 1's two causes: `WHERE (1=0)` for an empty tuple `where` (8.1 sent invalid SQL) and the join order/aliases of `includes` with joins | `cf9c0879ca`, `48f3e61a41`, `b0ded066af` | Intended | None |

No difference in the text, sanitizing, number, time and tag helpers; in any other type's cast, serialize,
deserialize or change detection; in UUID handling (despite the new fast path); in decimal scale rounding (despite
two changes there); in any PostgreSQL- or MySQL-only SQL; or in recognition and generation.

**Pre-existing, the same on 8.1 and main (not 8.2 regressions, recorded only):** `changed?` raises `ArgumentError:
comparison of Rational with BigDecimal failed` (or `… with NaN failed`) on the types that pass values through
unchanged (binary, PG range, money, hstore and others) when the old value is a Time or Date and the new one is a
NaN; round 3 traces it to ruby/date (see [Round 3](#changed-and-nan-a-rubydate-bug)); casting an integer array element `"x"` gives `0` while serializing it gives
`NULL`.


## Round 3: cross-version data, Strong Parameters, core extensions (2026-11-04)

During a rolling deploy 8.1 and 8.2 processes read each other's data. Same pins as before (8-1-stable
`6e09124217`, main `6c23cb8f2a`, Ruby 4.0.9); both trees run from a two-line app Gemfile with the shared gems pinned
to the same versions (sqlite3 2.10.2, msgpack 1.8.0, globalid 1.4.0, rack-session 2.1.2, connection_pool 2.5.5),
so only Rails differs. Harness and drivers: [`fixtures/corpus/rails-82-diff/round3/`](../../fixtures/corpus/rails-82-diff/round3/).

### Method

* **One process per tree writes, the other reads.** Each tree writes its data, then each tree reads both trees'
  data, giving four reads per configuration: 8.1 from 8.1, 8.1 from main, main from 8.1, main from main. A
  *cross* difference is a tree reading the other tree's data differently from its own (the rolling-deploy
  question); a *decode* difference is the two trees reading their own data differently. Values are generated
  from a fixed seed after Rails boots, with core Ruby calls only, so both trees build the same values.
* **Values (2,000 per family):** nil/booleans, Integers to ±2⁷⁰, Floats with NaN/±Infinity/−0.0, BigDecimals
  (NaN, 1e40, 39 digits), Rationals, Strings in UTF-8/binary/UTF-16/Latin-1, Symbols, SafeBuffers (safe and
  unsafe after `gsub!`), Time (UTC, local offsets, TimeWithZone in 8 zones, DateTime, Date), Durations, Ranges,
  TimeZones, Set/IPAddr/URI/Pathname/Regexp/Complex/Class, Active Record records (loaded, with loaded
  associations, new, changed, partial `select`), nested Arrays, Hashes and HWIAs.
* **Covered:** `Rails.cache` (FileStore) with the default coder and `marshal_7_0`, `marshal_7_1`, `message_pack`,
  each compressed and uncompressed, the 7.0 legacy format and `coder: Marshal`, with `expires_in` and `version`;
  `read_multi`. `MessageVerifier` (plain and url-safe SHA256) and `MessageEncryptor` (GCM, CBC, url-safe) with all
  five serializers, purposes and expiry, read with the same key and through a rotation; `Rails.application`
  message verifiers; `signed_id`, signed and plain GlobalIDs. Active Job: 2,000 argument lists with keyword
  arguments, GlobalIDs, Times with zones, Ranges, BigDecimals, Durations, Symbols, HWIAs, plus scheduled jobs;
  both the wire JSON and the deserialized job compared. Active Record encryption: non-deterministic,
  deterministic, `downcase`, `ignore_case`, `compress: false`, the MessagePack message serializer and a
  serialized JSON column, read back and queried through the deterministic columns; raw `encryptor` ciphertexts.
  Cookies and sessions through a real controller (CSRF on): plain, signed, encrypted and permanent cookies with
  expiry, session and flash, under cookie serializers `json`, `hybrid`, `marshal`, `message_pack`,
  `message_pack_allow_marshal`; the cache-store session (JSON and Marshal); CBC cookies written and read as
  GCM (`use_authenticated_cookie_encryption` flipped); `secret_key_base` rotated between writer and reader
  (cookie rotations and message verifier rotation); and main with `load_defaults "8.2"` (`message_serializer =
  :json`) against 8.1 with `"8.1"`. About 1.05 million reads in all.
* **Strong Parameters (3,000 generated params × filters):** `permit` with `action_on_unpermitted_parameters` nil,
  `:log` and `:raise` (including the logged keys), `require` (one and many), `expect`, `expect` with an array
  filter, bare `expect`, `expect!`, `fetch`/`dig`/`slice`/`except`, `to_h`/`to_hash`/`to_query`, unsafe access
  and transforms, `merge`, `inspect`, equality and hashing. Params hold strings, arrays, hashes, `"0"`/`"1"`
  indexed hashes, multiparameter keys and non-String scalars; filters nest scalars, `[]`, `{}`, arrays of hashes.
* **Core extensions:** 1,035 words (German, Turkish and random) × four locales with custom `:de`/`:tr`
  inflections and transliteration rules: pluralize/singularize with a locale, parameterize and transliterate
  with a locale, the same under `I18n.with_locale`; 3,000 Durations built from mixed units through every
  operator, `in_*`, `parts`, `build`, `parse`, `iso8601` and time/date arithmetic; 3,000 nested values through
  `as_json` (with `only`/`except`), `to_json`, `ActiveSupport::JSON.encode` and a decode round trip; 1,026
  numeric strings and 1,015 numbers through `to_i`/`to_f`/`to_d`, the `to_fs` formats, byte and duration helpers.

Not covered: Redis, Memcache and database-backed stores (the coders are shared with FileStore, the transports
are not); `encrypts … previous:` schemes; Active Storage and Action Cable payloads.

### Differences

**No cross-version difference.** In every configuration, each tree reads the other tree's data exactly as it
reads its own: every cache entry, message, signed ID, GlobalID, job, encrypted attribute, cookie, session and
flash. Active Job's wire JSON is identical, and so are the lists of what each cache coder refused to write.

| Surface | Difference (8.1 → main) | Commit | Class | Action |
| --- | --- | --- | --- | --- |
| Marshal'd or MessagePack'd records (cache, messages) | Loaded records list their attributes in schema order | `61480bf2d1` (round 2 row) | Intended | None |
| A `TimeZone` serialized as JSON | The generic instance-variable dump now includes the zone's constant period for zones without transitions | `fbaf5cd9d0` | Intended (performance), harmless | None: a JSON'd TimeZone comes back as a Hash on both versions; Marshal'd and YAML'd zones load both ways (YAML goes through `initialize`) |
| Number helpers, encoding | UTF-8 instead of US-ASCII | `2ecce1b3b9` (round 1 row) | Intended | None |
| `Float::INFINITY.to_fs(:delimited)` | `"Infinity"` instead of `"In,fin,ity"` | `150e4c0443` (round 1 row) | Intended, in CHANGELOG | None |
| `Parameters#to_query` | Empty nested collections no longer add `a[][]` fragments or extra `&` (29 cases, all of this kind) | #57500/#57677 (round 1 row; F1 is the follow-up) | Intended, in CHANGELOG | None |

No difference in `permit`, `require`, `expect`, unpermitted-parameter logging or raising, or any other
Parameters method; and none in inflections with locales, Duration arithmetic and parts, JSON encoding of nested
values, or numeric and string conversions.

A harness artefact, recorded so nobody chases it: with the cache-store session, the four readers first shared
one store, and a read request consumes the flash and writes the session back. Whichever tree read first saw the
flash and the other did not. Reversing the order reversed the result; with one copy of the store per reader
all four reads agree.

### `changed?` and NaN: a ruby/date bug

The pre-existing `changed?` error from round 2 only happens with NaN (166 cases: 76 BigDecimal NaN, 90
`Float::NAN`; every other BigDecimal and Float compares fine). Same on 8.1 and main:

```ruby
person.born_on = Float::NAN   # attribute :born_on, :date; old value a Date
person.changed?               # ArgumentError: comparison of Rational with NaN failed
```

The chain: `Value#changed?` does `old_value != new_value`; ActiveSupport's `Time#<=>` hands a non-Time to
`to_datetime <=> other`; `Date#<=>` with a Numeric calls `cmp_gen`, which runs `rb_cmpint` on
`ajd <=> other`. `Rational#<=>` returns `nil` for a NaN, and `rb_cmpint` turns that `nil` into the
`ArgumentError`. `Date#==` comes from Comparable, so it raises too. Plain Ruby, no Rails
([`date_nan_repro.rb`](../../fixtures/corpus/rails-82-diff/round3/date_nan_repro.rb)): `Date.today <=> Float::NAN`
raises where `1 <=> Float::NAN`, `Rational(1) <=> Float::NAN` and `Time.now <=> Float::NAN` return `nil`.

**Rails side: no candidate.** A fix in `changed?` would special-case NaN in the type's comparison, the scattered
special-casing the readability gate rejects, for a cause that is not in Rails. Not deliberate in ruby/date
either: its documentation for `<=>` says it returns `nil` when the two are incomparable.

**Ruby side:** call it **Ruby 3**; opened as [ruby/date#199](https://github.com/ruby/date/pull/199) on 2026-11-04, with a test for both NaNs (the suite passes on 4.0.9 and master; the new test fails without the change). A one-line
change in `cmp_gen` returns `ajd <=> other` as is instead of forcing it through `rb_cmpint`
([patch](../../fixtures/corpus/rails-82-diff/patches/ruby-date-cmp-gen-nan.diff)). With it, `Date <=> NaN` is `nil`,
`Date == NaN` is `false`, `Date < NaN` raises `comparison of Date with NaN failed` as Comparable does for
Integers, and every other numeric comparison is unchanged; ruby/date's suite (148 tests, 162,573 assertions)
gives the same result with and without it on Ruby 4.0.9. No existing issue on bugs.ruby-lang.org or ruby/date.

> `Date#<=>` raises `ArgumentError` when the other value is a NaN (`Float::NAN` or `BigDecimal("NaN")`), where
> `Integer`, `Rational` and `Time` return `nil`, and `Date#==` raises with it because it goes through `<=>`.
> `cmp_gen` passes the result of `ajd <=> other` to `rb_cmpint`, which turns the `nil` that `Rational#<=>`
> returns for a NaN into an exception. Returning the result of `<=>` unchanged makes `Date` behave like the
> other numerics; frameworks that compare values of unknown types, such as Active Model's dirty tracking,
> then stop raising.

## Round 4: cache stores, Active Storage, Action Cable and Turbo, encryption previous schemes (2026-11-04)

Closes round 3's gaps with the same method: one process per tree writes, both trees read both trees' data, and
each reader works on its own copy of the database and storage. Pins as in round 3; both app Gemfiles also pin
redis 5.4.1, redis-client 0.28.0, dalli 4.3.10 (4.3.3 for the D1 finding below), solid_cache 1.0.10, turbo-rails
2.0.23, image_processing 2.0.1 and ruby-vips 2.3.0, against local Redis 7 and memcached 1.6.18. Harness:
[`fixtures/corpus/rails-82-diff/round4/`](../../fixtures/corpus/rails-82-diff/round4/).

### Method

* **Cache stores (1,200 values, round 3's generator):** `RedisCacheStore` (8.1 on the redis gem, main on
  redis-client), `MemCacheStore` and `SolidCache::Store`, each with the default coder, `marshal_7_1`,
  `message_pack` and both compressed: `write` with `expires_in` and `version`, `write_multi`, `increment`, read back
  with `read`, `read_multi`, `fetch_multi`, `exist?` and raw counter reads.
* **Active Storage (200 blobs: PNG and JPEG made with vips, text, binary, PDF, SVG, HTML, awkward filenames):**
  written and attached by one tree; the other resolves `signed_id` (plain, purpose, expiry), decodes variation
  keys, reads metadata, locates the attachment's signed GlobalID, and serves every URL the writer generated
  (blob redirect and proxy, `disposition: :attachment`, representation redirect and proxy, the
  `rails_blob_representation_path` form) through the app, following redirects to the Disk service and hashing
  the bytes. Variants (resize, fill, pad, rotate, crop, WebP, saver options) are processed by the reader.
* **Action Cable and Turbo:** broadcasts (`ActionCable.server.broadcast`, `broadcast_to` a record, Turbo
  `broadcast_replace_to`/`append_to`/`action_to` with attributes) captured on the Redis wire by a raw
  subscriber, then decoded by the other tree; `broadcasting_for` names compared with the reader's own; Turbo
  signed stream names verified; and 60 subscription identifiers decoded and subscribed through
  `ActionCable::Channel::TestCase` (streams, params, confirmation, transmissions).
* **Active Record encryption with previous schemes (406 values, writer → reader):** old keys → a rotated
  primary-key list with the old deterministic key as a previous scheme; plain columns → `support_unencrypted_data`
  with `extend_queries`; non-deterministic → deterministic with `previous: { deterministic: false }`; an
  attribute-level `previous: { key: }`; and a rollback (new keys read with only the old ones). Each row read,
  queried through its deterministic columns, and re-saved.

### Differences

**No cross-version difference.** Every reader reads the other tree's data exactly as it reads its own, in every
store, coder and configuration: cache values, counters and multi-reads; every Active Storage lookup, URL and
served body (including the reader-processed variants); every broadcast, broadcasting name, Turbo stream name and
subscription; and every encryption scenario (rotation, unencrypted-to-encrypted, non-deterministic to
deterministic and the attribute-level previous key decrypt and query; the rollback fails identically, as it
must). The decode-only differences are round 2's attribute order of loaded records.

| Surface | Difference (8.1 → main) | Commit | Class | Action |
| --- | --- | --- | --- | --- |
| `MemCacheStore#write_multi` with Dalli 4.1.0–4.3.5 and the binary protocol (Dalli 4's default) | Main writes through Dalli's `set_multi`, which waits out the socket timeout once per key in those versions (values are stored). `fetch_multi` with five misses: 5.6 s on main, 0.01 s on 8.1, same Dalli 4.3.3; cached collection rendering writes the same way. Dalli fixed it in 4.3.6 (`a2599dc`). Rails CI runs Dalli 5.0.6 and cannot see it. | #58066 (`dc40ef488b`), unreleased | **Accident** (interaction with a Dalli bug) | **D1**, below (queued) |
| `MemCacheStore#write_multi` return value | `nil` (or Dalli's server list with 4.3.3) instead of the entries Hash | #58066 | Undocumented, harmless | None: the return value was never documented and already differed per store |
| `ActionCable::Channel::ConnectionStub`, `ChannelStub` | Removed with the Action Cable server extraction (`879c139d57`); `stub_connection` now builds the app's connection class. Main's `Channel::TestCase` docs still say `connection` is "an ActionCable::Channel::ConnectionStub" | `879c139d57` | Intended; the stale doc line is a doc accident | Lead only (doc line), not a data-compatibility change |

### D1: avoid MemCacheStore bulk-write timeouts with older Dalli

* **Change:** in `MemCacheStore`, define the batched `write_multi_entries` only when
  `Gem::Version.new(Dalli::VERSION) >= Gem::Version.new("4.3.6")`, in the shape of the file's existing
  `delete_multi` gate (Dalli 5.0.6), instead of whenever `Dalli::Client` defines `set_multi`. The existing
  `set_multi` expectation test skips under the same condition. Lib +2/−1, test +1/−1, L0.
* **Verification:** `mem_cache_store_test.rb` on Rails' bundle (Dalli 5.0.6): 347 runs, 0 failures, 0 skips
  with and without the patch. With the patch, `fetch_multi` with five misses takes 0.00 s on Dalli 4.3.3 (key by
  key again); Dalli 4.3.10 and 5.0.6 keep the batched path. No test can fail on main in Rails' bundle because the
  bug needs Dalli < 4.3.6; the `delete_multi` gate has no version test either.
* **Upstream search:** no rails/rails issue or PR on `set_multi` timing; the merged `write_multi` PRs (#58066,
  #59398, #59486, #59566, #59573) don't touch the gate.
* **Dalli fix:** [`a2599dc`](https://github.com/petergoldstein/dalli/commit/a2599dc6027bd1743e1933fedb90b501a8654e70). In 4.3.5, binary `pipelined_set` calls
  `storage_req(:setq, …)` without `quiet: true`, so `storage_req` waits for a reply; 4.3.6 passes `quiet: true`, which skips the flush and the reply read.
* **Review:** Sol "open with nits" (title, comment, skip reason, body wording); applied.
* **Branch:** `thomasklemm:thomasklemm/memcache-set-multi-dalli-version` at `ebb011880e` on main `d7875e3fb1`
  ([patch](../../fixtures/corpus/rails-82-diff/patches/d1-memcache-set-multi-dalli-version.patch)). Queued in
  the PR queue with [the body](../../bench/upstream/rails_82_diff/d1-body.md); opened when a slot frees up
  under the 15-open-PR limit.

Body: [`bench/upstream/rails_82_diff/d1-body.md`](../../bench/upstream/rails_82_diff/d1-body.md).

Harness artefacts, recorded so nobody chases them: `MemCacheStore#clear` flushes the whole server and
`SolidCache::Store#clear` deletes every entry, so a writer that cleared its namespace first wiped the other
tree's data (now no clear; servers flushed once per run); an `encryption.previous` entry with `primary_key:`
raises `NoMethodError` on both versions (key rotation uses a `primary_key` list); a quarter of the generated
"images" are random bytes, which vips refuses identically on both trees.
