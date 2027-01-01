# What Rails costs under YJIT: a flat profile and one fix

**Under YJIT, no single line of Rails is worth much in a whole request, apart from the exception that RIN1 already removes.** That one costs 0.7% on average and 8% on RubyGems. The next line
costs 0.32%. One method was worth a prototype: `Time#advance`, the date step in `30.days.ago`. Without its detour through a `Date`,
Lobsters' home page and a page with its 100 newest stories run **2.0% fewer instructions under YJIT** and 1.2 to 1.4% fewer in the interpreter.

[TAD1](../../bench/upstream/pr-queue/items/TAD1.md) is that change. Astra approved it. It is not ready to open: calls that advance by months, or a time with a
fixed offset, run 0.4 to 3.2% more instructions, and Thomas has to accept that. It also helps few pages: `Time#advance` costs 0.2% or more in 32 of 149 workloads.

Ruby 4.1.0 (`149c31e378`) with YJIT, Rails main [`ec92f1ca33`](https://github.com/rails/rails/commit/ec92f1ca332c861d05d0cb96abca379e92e222b5),
2027-01-01, 16 vCPUs. 12 census apps and 149 requests, jobs and mailers; CASA, Discourse, Hackatime, Loomio, Mastodon, PingCRM
and RubyGems run on PostgreSQL. The heavier pages of [ce2](../../bench/upstream/ce2/README.md) are included for blog, Fizzy and Lobsters.
[Commands](../../bench/upstream/yjit_rails/README.md); raw [profiles](https://github.com/thomasklemm/lowrail-data/blob/98ae6c8bed563bfcadb395bea8b992d64c741343/bench/upstream/yjit_rails/profiles-2027-01-01.tar.xz) and [runs](https://github.com/thomasklemm/lowrail-data/blob/98ae6c8bed563bfcadb395bea8b992d64c741343/bench/upstream/time_advance/runs-2027-01-01.tar.xz).

## Where the time goes: C code first, then calls

| Share of CPU samples | Mean of 12 apps | Range |
| --- | ---: | ---: |
| C functions | 55.3% | 50.1% (Fizzy) to 62.0% (PingCRM) |
| call dispatch and other VM helpers called from compiled code | 19.3% | 15.8% (PingCRM) to 23.5% (Mastodon) |
| compiled Ruby code | 17.8% | 14.6% to 20.9% |
| garbage collection | 3.8% | 2.5% to 5.8% |
| allocation | 2.7% | 1.7% to 4.1% |
| interpreter | 1.2% | 0.5% to 2.5% |

Each sample is charged to the nearest compiled Ruby line, so a C function counts for the line that called it; 23% of samples have no such line
([limits](#what-this-doesnt-show)). Workloads weigh the same within an
app, and apps weigh the same in the mean.

**Side exits don't matter.** YJIT leaves compiled code for the interpreter 5 to 246 times per operation, averaged per app. Tracing the exits of Fizzy, Mastodon and
RubyGems shows one Rails line above 0.3 exits per operation: `klass != base` in `ScopeRegistry#value_for`, with 1.4.

**Slow calls are spread thin.** Sends that YJIT does not specialize cost 7.5% of a request from Rails code in total. The costliest
line is 0.17%. Fixing any one of them can't show in a request.

## The ranking: no line above 0.32%, except the one RIN1 fixes

Lines, charged as above. The interpreter columns are instructions over 8 apps and 83 workloads, so compare the ranks and not the
percentages.

| Rails line | YJIT mean | Highest app | Interpreter share (rank) | Result |
| --- | ---: | ---: | ---: | --- |
| `renderable.rb:21` `render` | 0.70% | 8.0% RubyGems | | open as [RIN1](../../bench/upstream/pr-queue/items/RIN1.md) |
| `query_cache.rb:278` `super` in `select_all` | 0.32% | 0.60% Loomio | 0.03% (455) | YJIT only, see below |
| `arel/visitors/visitor.rb:35` `visit` | 0.29% | 0.49% Loomio | 0.22% (25) | dispatch is the visitor's job |
| `core_ext/erb/util.rb:170` `xml_name_escape` | 0.29% | 0.64% blog | 0.83% (1) | C time in the regexp; earlier items cover it |
| `predicate_builder.rb:146` `expand_from_hash` | 0.28% | 0.50% Loomio | 0.11% (84) | the work itself |
| `query_cache.rb:55` cache key | 0.28% | 0.51% Writebook | 0.15% (49) | the work itself: hashes SQL and binds |
| `callbacks.rb:399` calls the callback method | 0.26% | 0.63% PingCRM | 0.04% (267) | YJIT only |
| `inflector/methods.rb:446` | 0.26% | 1.16% PingCRM | | rejected before, see below |
| `relation/delegation.rb:146` `create` | 0.25% | 0.43% Mastodon | 0.16% (45) | no cheaper exact form found |
| `reflection.rb:13` `_reflections` | 0.23% | 0.42% CASA | 0.18% (33) | YJIT mostly: class receivers |

Lines hide methods whose cost sits below them, so methods were ranked too, with everything they call. Framework entry points such as `run_callbacks`
are left out.

| Method | Mean | Highest workload | Workloads at 0.2% or more | Result |
| --- | ---: | --- | ---: | --- |
| `connection_pool` | 0.48% | 1.7%, a Fizzy webhook job | 109 of 149 | reads live connection state; skipping one check would save about 100 of 800 ns |
| `Duration#sum` (`30.days.ago`) | 0.40% | 7.2%, 100 newest Lobsters stories | 45 | **`Time#advance` below it is the prototype** |
| `apply_inflections` | 0.33% | 3.0%, 100 blog articles | 44 | a result cache was rejected on 2026-11-03; one combined regexp was rejected in #35459 and is slower (5.3 against 4.4 µs) |
| `current_scope` | 0.31% | 0.9%, a Loomio job | 105 | reads the scope of the current thread; no cheaper exact form found |
| `xml_name_escape` | 0.29% | 2.6%, 100 blog articles | 47 | earlier items |
| `emitting?` | 0.27% | 2.0%, blog's `article.json` | 59 | held as [RF2](../../bench/upstream/pr-queue/items/RF2.md) |
| `has_default_scope?` | 0.24% | 0.9%, a Mastodon job | 81 | the owner check is deliberate (#59234) |
| `index_for_name` | 0.23% | 2.8%, blog's `articles.json` | 61 | one hash lookup per attribute |
| `Time#advance` | 0.17% | 2.1%, 100 newest Lobsters stories | 32 | prototype TAD1 |

TZInfo's period search costs 1.2% of that Lobsters page and up to 2.1% of Loomio's dashboard. #61002 tried to reuse the period and was closed in December as too much code for the gain.

## The prototype: `Time#advance` by whole days (TAD1)

`Time#advance` turns the time into a `Date`, advances it and builds a new time. For a UTC time and whole days or weeks, TAD1 adds seconds instead.
`TimeWithZone` keeps its local time as a UTC `Time`, so `30.days.ago`, `tomorrow` and `beginning_of_week` use it too. Nothing else in Rails takes this detour for a
`Time`; `DateTime#advance` also goes through a `Date`, but rarely runs.

| Whole request, main → TAD1 | YJIT instructions | A/A | Interpreter instructions | A/A | Objects |
| --- | ---: | ---: | ---: | ---: | ---: |
| Lobsters, 100 newest stories (ce2) | −2.05% | +0.01% | −1.44% | −0.02% | −3,610 of 83,344 |
| Lobsters home | −2.05% | +0.01% | −1.23% | +0.02% | −908 of 24,261 |
| Lobsters active | no claim | −2.58% | −1.21% | −0.02% | −906 of 24,514 |

Ten requests each after 40 to warm up. YJIT still compiled 20 to 38 methods in those windows, about as many on both sides except in the run without a claim.

Time under YJIT, 160 rounds: active −3.2% [−4.1, −2.3], home −3.1% [−3.8, −2.0], story −2.3% [−3.6, −1.3], each with an A/A interval that contains 0. All 11 Lobsters
workloads together: −1.1% [−1.5, −0.8]. Two copies of TAD1 differ by 0.6% there, so take the instructions as the size of the gain. In the interpreter, 80 rounds
don't separate the change from noise (−0.5% [−1.1, +0.2]). On an earlier version of the patch, Hackatime and the ce2 pages showed no gain in time beyond their A/A.

| Per call, instructions | 4.1.0 YJIT | 4.1.0 interpreter | 4.1.0 ZJIT | 4.0.10 YJIT | 4.0.10 interpreter | Objects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `utc.advance(days: -30)` | −58.5% | −56.8% | −57.8% | −59.2% | −56.4% | 9 → 4 |
| `30.days.ago`, New York | −31.2% | −20.9% | −29.4% | −31.0% | −20.6% | 18 → 13 |
| `beginning_of_week`, New York | −28.6% | −19.6% | −27.9% | −28.5% | −19.1% | 16 → 11 |
| `utc.advance(months: -1)` | **+2.0%** | **+3.2%** | **+1.6%** | **+1.8%** | **+3.1%** | 8 → 8 |
| `offset_time.advance(days: -1)` | +0.4% | +1.2% | +0.8% | +0.4% | +1.0% | 9 → 9 |

A/A is at most 0.4% in every cell. ZJIT allocates one object less than shown in the New York rows.

**The loss is the price of asking.** Calls that need the calendar now first check `utc?` and the two options. In time that is 0.03 to 0.05 µs of 1.4 µs: months +3.1% [+0.6, +5.8] and offset times
+2.5% [+0.5, +4.0] under ZJIT over 30 rounds, and months −7.1% calls per second under YJIT (A/A 4.2%). A day step saves about 0.9 µs.

**Results stay the same.** Eight environments (two bigdecimal versions, two time zones, with and without leap seconds in the zone data) with about 143,000 cases each show no difference from main. The reviews found two
that the first version got wrong: BigDecimal days under `BigDecimal.limit` with bigdecimal 3.x, and days across a leap second. Each has a guard now. No test in the patch covers the guards, because
Rails locks bigdecimal 4.1.2 and its CI has no leap-second zone data; the [probe](../../bench/upstream/time_advance/README.md) does. Code that overrides `Time#change` on a time no longer sees the call.

## YJIT-only costs: recorded, not built

Rails doesn't take JIT workarounds, and the Ruby team asked for no more YJIT performance PRs, so these have numbers and no patch.
Counts are per operation, averaged per app.

| Cause | Count | Where in Rails | YJIT lead |
| --- | ---: | --- | --- |
| `super` in a module prepended to or extended into a singleton class is never specialized | 37 to 4,554 | `ERB::Util.html_escape` | [#19487](https://github.com/ruby/ruby/pull/19487) covers Class and Module receivers |
| megamorphic sends | 42 to 33,106 | `visit`, `_reflections`, `current_scope`, `create`: on Fizzy, where they were traced, most of the top Rails sites call a method on a model class, and each model class has its own singleton class | none recorded |
| `...` forwarding | 62 to 2,943 | wrappers and delegation | [#19671](https://github.com/ruby/ruby/pull/19671) |
| `&:symbol` blocks | 8 to 7,119 | `map(&:name)` and the like | [yjit-leads](yjit-leads.md) |

`super` in `select_all` and the callback `send` rank 2 and 7 among lines under YJIT and 455 and 267 in the interpreter. Both calls are necessary. Avoiding the slow kind of call would
mean renaming or inlining methods for the compiler's sake.

## What this doesn't show

* Samples say where time goes. Only the prototype was measured with and without a change.
* Shares come from a Ruby built with frame pointers and a patch that names compiled code. Timings and instruction counts use the unpatched pin.
* **23% of the samples reach no Ruby line** (14% blog to 32% Discourse). Most are in native code that perf could not name; the rest are mainly malloc, system calls and the
  PostgreSQL client. Line and method shares are therefore lower bounds: spread evenly, the missing part would make them 1.3 times as large.
  It doesn't change their order much unless it belongs to a few lines, which this data can't show.
* Client and database server time is left out. An app that waits longer for its database has smaller shares than these.
* 8.2 against 8.1 under YJIT is measured in a round of its own; [the earlier comparison](rails-82-vs-81-cost.md) found RIN1's regression.
