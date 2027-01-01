# slim-i18n's ideas for i18n (2027-01-01)

**Wait for the open PR i18n#772 instead of opening more small PRs. It saves most, but [changes some results](#what-i18n772-changes). Of slim-i18n's own ideas, one can be exact in i18n and is
worth having: keep each text split at its placeholders (P3 below). Offer it to Sampo Kuokkanen, whose idea it is, once
#772 is settled.** The other ideas change behaviour or save almost nothing under YJIT.

[slim-i18n](https://github.com/sampokuokkanen/slim-i18n) is Sampo's smaller, faster i18n (MIT). Its README claims 2 to 7 times
faster translations, and the object counts behind that reproduce here exactly. Translation is a small part of most
requests, though: i18n took 1.07% of request CPU under YJIT on average and 0.24% at the median over the 213 workloads of
the [November census](gem-request-census.md). So no change to i18n moves a typical request by more than about 1%.

## Ranking

| | Idea | YJIT instructions, `t` plain / `name:` | Exact? | Recommendation |
| --- | --- | ---: | --- | --- |
| 1 | i18n#772 by Esteve Castells (not from slim-i18n) | −29.7% / −6.5% | No, [four differences](#what-i18n772-changes) | **Wait for it.** Together with Sampo's #759 and our four PRs it takes 7.1% of the instructions and 559 of 3,802 objects off a blog request that renders validation errors |
| 2 | **P3**: texts split at their placeholders, kept | none / −28.4% | Yes, except two error cases [named below](#the-prototypes) | **Hold, and offer it to Sampo.** Largest exact saving for interpolated texts, which #772 hardly touches |
| 3 | **P2**: return plain entries before the `catch` in `Fallbacks#resolve_entry` | −2.8% / −1.9% | Yes | Hold. #772 does the same in `Base#resolve`; it fits there as two more lines |
| 4 | **P1**: keep the union of the default patterns | none / −12.8% | Yes | Drop while P3 is possible, because P3 skips the same work and more |
| 5 | Configuration read once per translation | −5.7% / −3.0% | Yes | Nothing to do: already in #772 |
| 6 | Translations under their whole keys | −24.7% / −13.4% | No | Not worth it in `Backend::Simple` |
| 7 | One fast path for everything it is sure of | −43.9% / −18.0% | No | Not worth it: 7,696 differences in our version |
| 8 | Date formats split once | `l`: −7.0% | No | Not worth it: 2 more objects, 296 differences |
| 9 | Locale as a Symbol in fiber storage | −1.4% / −0.9% | No | Not worth it: a child fiber's locale reaches its parent |
| 10 | Frozen tables, replaced on every change | −0.6% / −0.2% | No | Not worth it for speed. Ractor support (i18n#741) is the better reason |

P1 to P3 are local prototypes, not pushed: [patches](../../bench/upstream/slim_i18n/patches/). None of them passes our own bar
for performance PRs on its own ([DECISIONS](../DECISIONS.md): large relevance), so the state for P2 and P3 is `held`.

## Where the five calls spend their work

Ruby 4.1.0, i18n `a0a416e570`, `Backend::Simple` with `Fallbacks`. Instructions are Callgrind's, per call, with the base measured
twice (A/A at most 0.6%, except two cells in the tables below at 0.9% and 1.3%).
"Open PRs" is #772, #759 and our #763 to #766 merged together. They merge cleanly.

| Call | Objects: i18n | slim-i18n | #772 | Open PRs | Instructions, YJIT: i18n | slim-i18n | Open PRs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `t("shop.title")` | 11 | 2 | 5 | 4 | 25,555 | −78.7% | −31.0% |
| `t` with `name:` | 19 | 2 | 15 | 14 | 47,025 | −83.0% | −5.0% |
| `t` with `count:` | 18 | 3 | 14 | 13 | 48,100 | −81.9% | −4.9% |
| `t` with `default: [sym, str]` | 34 | 5 | 23 | 22 | 62,686 | −70.5% | −21.7% |
| `l(time)` | 46 | 27 | 30 | 23 | 108,011 | −54.8% | −25.1% |

* **A plain `t` makes 145 method calls to return one String, slim-i18n 40.** i18n reads its configuration five times, walks
  the key segment by segment, enters `catch` three times and copies the options twice. No single step is large.
* **Interpolation adds 8 objects and 21,000 instructions.** `gsub` with a block is 18% of the time. Another 9% goes into
  hashing the Array of patterns, only to find the same union again.
* **A `default:` list costs two misses.** Each miss builds a `MissingTranslation` and throws it.
* **`l` is three translations plus a `gsub` over the format.** So every saving in a plain `t` counts three times there.

## What each idea saves on its own

Change in Callgrind instructions per call, interpreter / YJIT. Cells within the A/A are left empty.

| Idea | plain | `name:` | `count:` | `default:` | `l` | Differences in the probe |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Texts split, in our exact version (P3) | | −14.0 / −28.4% | −12.3 / −24.9% | | | 0 |
| Whole keys | −23.8 / −24.7% | −16.1 / −13.4% | −15.4 / −13.1% | +6.3 / +4.2% | −19.9 / −18.4% | 24: in-place changes and deletions are missed |
| Fast path before the `catch` | −33.4 / −43.9% | −19.0 / −18.0% | −18.7 / −15.6% | −32.9 / −34.3% | −23.4 / −23.1% | 7,696: skips methods of included modules, nested defaults |
| Configuration read once | −12.2 / −5.7% | −8.4 / −3.0% | −8.0 / −2.9% | −8.7 / −4.2% | −6.6 / −3.0% | 0 |
| Locale Symbol in fiber storage | −11.9 / −1.4% | −10.0 / −0.9% | −9.6 / −1.1% | −9.3 / −1.0% | −10.5 / −1.4% | 3: child fibers and threads, `Config#set!` |
| Frozen tables | −2.6 / −0.6% | −1.9 / −0.2% | −2.1 / −0.1% | −2.5 / −0.2% | −2.1 / −0.5% | 32: in-place changes raise FrozenError |
| Date formats split once | | | | | −1.7 / −7.0% | 296, all in `l` |
| All of them | −73.6 / −74.2% | −67.3 / −71.0% | −65.9 / −69.1% | −36.0 / −31.9% | −58.2 / −52.7% | 8,151 |
| slim-i18n itself | −76.6 / −78.7% | −76.8 / −83.0% | −75.8 / −81.9% | −71.6 / −70.5% | −59.1 / −54.8% | 5,242 of 500,897 |

Most of slim-i18n's speed for a plain `t` comes from the whole keys and the fast path, so it isn't reachable with the same
behaviour. The differences above are those of our short versions of each idea; slim-i18n handles some of these
cases more carefully.

**Whole keys also cost start-up and memory.** With 20,000 texts in four locales, slim-i18n's first translations take 187 ms
instead of 0.5 ms, its tables add 5.7 MB, and the next translation after any `store_translations` takes 32 ms instead of
about 10 µs. An app that stores translations at run time would notice the last one.

Most of slim-i18n's 5,242 differences are intended. 2,970 (`nil` keys), 392 (plural forms) and 216 (date formats) come from
i18n's open PRs #770, #769 and #768, which Sampo merged into it. Another 778 leave the caller's `default:` intact where
i18n shortens it. One case looks unintended and may interest him: `resolve: false` with a Symbol `default:` returns the
text, where i18n returns the Symbol (470 observations). A single UTF-16 text also makes slim-i18n raise for its whole locale.

## The prototypes

All three pass i18n's suite (1,607 runs) on Ruby 4.1.0 and 4.0.10, and on 4.1.0 they
show 0 differences from unmodified i18n in the probe: 643,157 observations of `t`, `l`, backends, modules, links, fallbacks,
procs, changes at run time, patterns and locales.

**P3, texts split once** ([diff](../../bench/upstream/slim_i18n/patches/p3-split-texts.diff), +48 −7 lines). `interpolate_hash` keeps
each text as literals and Symbols and fills them in, instead of running `gsub` every time. Texts with `%%` or `%<x>`, String
subclasses and apps with their own patterns take the old path, and the check for reserved keys stays as it is.

* **Per call:** `name:` 19 to 12 objects, `count:` 18 to 14; ZJIT −27.1% and −24.9%. On top of the open PRs, `name:`
  goes from −5.0% to −33.4%, and to 7 objects.
* **Second probe:** 60,000 generated texts and values for each of five seeds, in eight encodings. 12 to 16 observations
  per seed differ, all in the wording of the `Encoding::CompatibilityError` for a UTF-16 value in an ASCII text.
* **Not equal, by reading:** a missing-argument handler or proc that changes the text it is given makes `gsub` raise
  "string modified". P3 ignores the change.
* **Open question for the maintainers:** the cache holds 1,000 texts (about 0.2 MB), because a `default:` can contain user
  data. Later texts use `gsub` and cost 3.8% more than today. slim-i18n avoids the limit by keeping the parts in its own
  tables, which i18n can't do for a Hash that callers may change.

**P2, plain entries before the `catch`** ([diff](../../bench/upstream/slim_i18n/patches/p2-resolve-entry.diff), +3 −4 lines). −1.3% to −2.8%
under YJIT on all five calls, −1.0% to −2.8% under ZJIT, no objects.

**P1, union of the default patterns kept** ([diff](../../bench/upstream/slim_i18n/patches/p1-default-pattern.diff), +5 −1 lines).
−12.8% and −12.4% under YJIT for `name:` and `count:`, about the same under ZJIT, no objects.

**i18n's suite alone would not protect them.** One plausible wrong version of P1, one of P2 and three of P3 pass it, for
example P3 building its result in UTF-8 or adding the literal before it converts the value. The probes catch all of them,
so a PR needs a test for each.

## What i18n#772 changes

Head `cb3ab7636a` against master `a0a416e570`, Ruby 4.1.0 ([script](../../bench/upstream/slim_i18n/pr772_differences.rb)). Found in review; the large
probe shows only the last one.

* **Unknown locales stay in memory.** `lookup` now reads `translations[locale]` before it asks `key?`, and that Hash creates an entry on
  read. With `enforce_available_locales` off, 1,000 lookups with unknown locales leave 1,000 empty Hashes; on master none.
* **Numeric locales are not found.** `I18n.t(:hello, locale: :"123")` misses a stored translation, for the same reason.
* **Invalid UTF-8 passes.** A text with invalid bytes is returned; master raises `ArgumentError`.
* **Other errors for wrong arguments** to `I18n.interpolate` and `interpolate_hash`, for example `NoMethodError` instead of
  `I18n::ArgumentError` for `interpolate(nil, nil)`.

## What a real request gains

The census blog with Rails `e0ab9a5c59` and YJIT, per request, in windows where YJIT compiled nothing. Base is the mean of two runs.

| Request | Base | A/A | Open PRs | P3 | Both | slim-i18n |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| POST with validation errors (422), instructions | 9.11M | ±0.2% | **−7.1%** | −2.0% | **−8.6%** | +4.2% |
| ⤷ objects | 3,800 | ±1 | −559 | −70 | −607 | −413 |
| GET edit form, instructions | 4.14M | ±0.5% | −1.9% | −1.0% | −2.0% | −0.8% |
| ⤷ objects | 1,643 | ±1 | −63 | −8 | −67 | −72 |
| GET list, instructions | 5.51M | ±0.1% | +0.5% | −0.4% | −0.4% | 0.0% |

**The open PRs already save more in the 422 request than slim-i18n does.** slim-i18n allocates less there than i18n, yet takes
4.2% more instructions. We measured that once and did not find the cause. The columns come from two batches, each with its own base.
Alone, #772 saves 506 objects in this request, our four PRs 50, P1 and P2 none.

`interpolate_hash` is 0.046% of request CPU on average and 0.18% in the app where it is largest (blog), and
`Fallbacks#resolve_entry` 0.021% and 0.13%. These are upper limits for P1/P3 and P2. Apps that render many forms and error
messages gain most: i18n is 4.0% of request CPU in Sure, 3.9% in the blog, 2.3% in redprints-cfp and 2.0% in Docuseal.

## Who has what open, and the chances

| PRs | What | Relation |
| --- | --- | --- |
| #772 (Castells) | Allocations and regex checks in `t` | The largest saving, with [four differences](#what-i18n772-changes). Contains the configuration read once and P2's idea for `Base#resolve`, and makes our held C2 and C3 mostly pointless |
| #758, #759 (Sampo) | One Array per `t`; `l` with a format key | #758 is covered by #772. **#759 is independent** and saves 4 of 46 objects in `l` |
| #763 to #766 (ours) | Fallbacks and the fiber-storage check | Merge cleanly with #772 and #759. **#763 saves 2 objects on Ruby 4.0.10 and none on 4.1.0**, where `Symbol#to_s` no longer allocates |
| #757, #716, #718 | Lazy loading, `flatten_keys`, `with_locale` | No overlap |
| #741 (Ractors) | Freezes patterns and caches | Changes the same lines as P1 and P3. P3's cache would have to become Ractor-local |

**The repository is slow, not closed.** Since 2023 it merged 45 outside PRs, half of them within 12 days and the slowest after 266,
usually several at once. Nothing opened since November has had a response, and the last merge was on 2026-10-24. Other
authors' performance PRs wait in the same queue. A fifth PR of ours that touches #772's lines would make the
next batch harder to merge, so one larger change that others back has better chances than more small ones.

## Next steps, all needing Thomas

1. Decide whether to tell #772's author about the locale hashes that pile up.
2. Ask Sampo whether he wants to propose P3 himself. If we open it, credit him and wait for #772, whose lines it touches.
3. Decide about #763: its body should say that it no longer saves objects on Ruby 4.1.
4. Leave the whole-key tables to slim-i18n, or to an opt-in backend if Sampo proposes one. i18n's own `Memoize` module already
   keeps whole keys, but saves only 1 to 4 objects per call.

## Method and limits

Scripts, patches and how to run them: [bench/upstream/slim_i18n](../../bench/upstream/slim_i18n/README.md). Raw runs:
[archive](https://github.com/thomasklemm/lowrail-data/blob/c67c0b1525c5fca4b6e02ad3736d4bf214a2831a/bench/upstream/slim_i18n/runs-2027-01-01.tar.xz)
(9.2 MB, local paths replaced). slim-i18n's code ran in an empty environment without credentials.

* The README's times are for 4.1-dev and another machine. Our single run of its benchmark gave ratios of 2.5 to 7.5 under YJIT
  without an A/A, so this page claims instructions and objects, not time.
* The request numbers cover one app, the census blog. The census shares are from 2026-11-03 on Ruby 4.0.7.
* JRuby and TruffleRuby were not run. The suites ran on Ruby 4.1.0 and 4.0.10, not on 3.1 to 3.4, which i18n also supports.
