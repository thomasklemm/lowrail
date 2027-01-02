# Rails main against 8.1.4.1: one costly regression, and it has a fix

**In the interpreter, Rails main is cheaper than 8.1.4.1 on 67 of 75 requests and jobs. Seven cost over 1% more, all on rubygems.org, and six of those
have one cause:** main raises and rescues an exception for every component whose `render_in` takes one argument. That is every
component of phlex-rails 2.x. [RIN1](../../bench/upstream/pr-queue/items/RIN1.md), open since 2027-01-01 as #61364, was written for
correctness and also removes this cost. Under YJIT the home page goes from +21.0% against 8.1 to −13.2%.

**Under YJIT 68 of 75 operations fell by more than 1% and six rose, all six rubygems.org pages with that cause.** The seventh rise in the
interpreter, rubygems.org's `UploadNamesFileJob`, [comes mostly from structured events](#uploadnamesfilejob-two-thirds-of-the-rise-builds-events-nobody-reads) that
nobody reads there. Under YJIT that job is 2% cheaper than on 8.1.

Two smaller increases have a small, exact fix, prototyped here: reading the connection lease (#60924, on every query) and
`author.post_ids` (#61262). Most other increases per call are the price of fixes for wrong results or unsafe state.

Rails main [`e0ab9a5c59`](https://github.com/rails/rails/commit/e0ab9a5c5961f05cf576670078cf138cebaa9cbb) (2027-01-01) against the tag v8.1.4.1
(`3f290b759c`), Ruby 4.1.0 (`149c31e378`), Intel Xeon 2.60 GHz, 4 vCPUs. Instruction counts are not time; where time was measured, it
says so. [Commands](../../bench/upstream/rails82_cost/README.md).

## Requests: everything fell except rubygems.org's pages

| App | Database | `load_defaults` | Operations | Instructions, YJIT | Instructions, interpreter | Objects |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| blog | SQLite | 8.1 | 10 | −23.5% | −15.4% | −541 |
| casa | PostgreSQL | 8.1 | 10 | −23.6% (9) | −14.2% | −5,921 |
| hackatime | PostgreSQL | 8.0 | 11 | −15.8% (12) | −7.2% | −1,314 (12) |
| pingcrm | PostgreSQL | 8.1 | 8 | −13.1% | −7.5% | −504 |
| react-starter-kit | SQLite | 8.1 | 8 | −15.5% | −13.4% | −414 |
| redprints-cfp | SQLite | 8.1 | 8 | −15.8% | −12.0% | −440 |
| **rubygems.org** | PostgreSQL | 8.1 | 12 | **+21.0% to −17.3%** | **+2.5%** | −640 |
| writebook | SQLite | 7.2 | 8 | −15.0% | −10.9% | −1,296 |
| All | | | 75 | −15.5% (75) | −10.2% | −669 (76) |

Medians of the change per operation, two runs a side, interleaved; `load_defaults` is the same on both sides. In brackets: how many operations, where not all.
The 75 operations under YJIT include hackatime's job and leave out casa's `GET case contacts`. All were flat, meaning no measured window compiled anything; 68 fell by
more than 1%, six rubygems.org pages rose and casa's sign-in, which is nearly all password hashing, stayed (−0.2%). hackatime fell on all 12 operations, from −10.3%
(settings) to −32.9% (its job). In the interpreter 66 operations fell by more than 1% and 7 rose. By objects one of 76 rose:
rubygems.org's home page, +150.

**Both versions do the same work.** Statuses and cache events match on all 76 operations. Bodies that are stable by themselves differ only in `button_to`'s markup (#50312), the order of a
volunteer's cases on casa's volunteers page, which now come from a join, and the key order of casa's case JSON. 22 bodies contain random texts, sponsors or ids and can't be compared exactly.
No request and no per-call case runs more queries on main. Four run fewer: casa supervisors 32 → 23 and volunteers 24 → 22, hackatime
projects 25 → 24, writebook's page update 26 → 25. Main also sends a `render_template` event per component (#50623).

**The fall against 8.1 was checked.** On the 42 operations of the five small apps it is −11.75% in the interpreter.
[Census 12](rails-main-census-12.md) measured the same 42 against the same v8.1.4.1 on 2026-11-27, on Ruby 4.0.9: −8.80%. Census 8's unmodified harness,
run again here, gives −11.93%. Native time per request fell too, by medians of 1% (writebook) to 16% (blog), from windows too short to claim a
number. [Census 16](rails-main-census-2026-12-29.md)'s −0.57% is no contradiction: it compared main with main a week earlier, this compares main with the
last release, 3,434 first-parent commits apart.

Writes lost some of their lead since census 12: blog's article update went from −12.5% to −8.0% and pingcrm's contact update from
−8.2% to −5.4%. That fits the December fixes to transactions and connections below; the two requests were not bisected again.

## Components with a one-argument `render_in` raise an exception per render

| rubygems.org page | Exceptions | Main vs 8.1, interpreter | Main vs 8.1, YJIT | RIN1 vs main, interpreter | RIN1 vs main, YJIT | Objects, 8.1 / main / RIN1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| home | 6 | +12.6% | +21.0% | −19.4% | −28.3% | 6,172 / 6,321 / 4,709 |
| organization | 7 | +6.6% | +11.5% | −13.2% | −21.1% | 11,725 / 11,064 / 8,949 |
| gems index | 7 | +5.0% | +11.2% | −17.3% | −26.7% | 9,274 / 8,767 / 6,730 |
| gem show | 10 | +4.9% | +9.3% | −13.2% | −21.7% | 15,921 / 14,857 / 11,816 |
| profile gem search | 4 | +2.7% | +3.8% | −9.1% | −14.9% | 10,560 / 9,459 / 8,215 |
| profile | 4 | +2.3% | +3.3% | −8.9% | −14.4% | 10,914 / 9,715 / 8,467 |
| gem versions | 4 | −2.2% | −2.1% | −8.6% | −14.8% | 11,322 / 9,453 / 8,168 |

A/A is at most 0.2% in the interpreter. Under YJIT it is at most 0.7%, except for the profile (1.6%) and the organization page (1.4%). With RIN1 every one of the seven
pages costs less than on 8.1: −6.6% to −13.2% in the interpreter, −11.4% (profile) to −18.5% (gems index) under YJIT.

#50623 passes `locals:` to every `render_in` and falls back for methods that take only the view context. It looked at the arity first.
**#59403 calls first and rescues the `ArgumentError` instead**, to save that check for components that accept keywords. Against its parent it costs the gems index
+33.7% and the organization page +26.0% under YJIT (A/A 0.2%), more than main's whole rise over 8.1. For the others every render now
raises, and Ruby builds about one backtrace string per stack frame: 1,205 to 2,934 strings per page, and about a million instructions per render at
rubygems.org's stack depth.

Per call, in production mode with deprecations off and log level `fatal`:

| `render(component)` | 8.1.4.1 | Main | RIN1 | RIN1 without the hash |
| --- | ---: | ---: | ---: | ---: |
| One argument, instructions, YJIT | 1,931 | 136,284 | 8,208 | 8,088 |
| One argument, 100 frames deeper | 44,668 | 516,606 | 50,946 | 50,827 |
| Keywords | 2,248 | 8,455 | 8,843 | 8,405 |
| One argument, time, YJIT, log level `info` | 0.08 µs | 12 µs | 1.0 µs | 0.9 µs |
| Keywords, time, YJIT, log level `info` | 0.07 µs | 1.0 µs | 1.0 µs | 0.9 µs |

What is left above 8.1 is the render event of #50623, which #59447 already halved. At log level `debug`, or with no logger set, the event itself adds about 8 µs.

**Who is affected:** phlex-rails before 3.0 (2026-12-15) and ViewComponent before 3.25 and 4.11 take one argument. Newer versions accept keywords and don't raise.
Until [RLL1](../../bench/upstream/pr-queue/items/RLL1.md) merges, a component that a controller renders directly still gets locals, so it still raises with RIN1.

**RIN1 stays as it is.** The variant that branches instead of building an options hash is kept as [a patch](../../bench/upstream/rails82_cost/rin1-without-hash.patch). It behaves like
RIN1 in all 336 cases of [the probe](../../bench/upstream/rails82_cost/render_in.rb), Action View's and Action Pack's tests pass, and it saves 0.1 µs. The coordinator decided that isn't worth new reviews.

## `UploadNamesFileJob`: two thirds of the rise builds events nobody reads

The job costs 3.7% more in the interpreter with the usual setup. Measured alone it swung by 6% between two runs of the same version, in native code that writes the file
and reads query results. Run after the app's other job and with glibc's fastbins off (`GLIBC_TUNABLES=glibc.malloc.mxfast=0`) it is steady: **+101,000 instructions, +4.7%, with an A/A of 0.06%**, and −43
objects. Alone it gives +5.6%, with an A/A of 1.2%. The prices below use the steady setup. Under YJIT the job is 2.1% cheaper than on 8.1 (−1.9% with the usual setup).

| Merge | Instructions | Against its parent | Verdict |
| --- | ---: | ---: | --- |
| #55900, log subscribers read structured events | +450,000 | +21.1% | Deliberate |
| #56761, drops events without a reader before building them | −382,000 | −14.7% | Takes most of #55900 back |
| #58764, Active Job in Ractors | +25,600 | +1.1% | Deliberate; job classes now pass `logger` on to a module |
| #58479, types can change a comparison | +14,100 | +0.6% | Deliberate: a feature |
| `9d4f4fa60c`, class attributes in Ractors | +12,100 | +0.5% | Deliberate; its message names the slowdown |
| #58049, query results go through `QueryIntent` | +5,900 | +0.3% | Deliberate: groundwork for asynchronous queries |
| #59373, builds the async query session when needed | −34,400 | −1.5% | Improvement |
| #59094, callbacks without a thunk | −15,600 | −0.7% | Improvement |

Two runs a side, A/A at most 0.35%. The remaining +25,000 are steps below 0.4% each, which the walk did not resolve. #59056 and #57725, which also touch these events, cost 0.2% each, within or near their A/A.

rubygems.org's other job, `UploadInfoFileJob`, rises by 1.5% in the steady setup (+0.4% in the usual one, where it is noisy). #55900 and #56761 leave +74,000 instructions
there, more than its whole rise of 51,000. Under YJIT it is 3.7% cheaper than on 8.1.

**The avoidable part is what #55900 and #56761 leave, +68,000.** On 8.1 nothing in this app subscribes to structured events, so the handlers are skipped. On main every Rails log
subscriber is a reader, and one reader for any framework switches the handlers of all frameworks on. rubygems.org logs through rails_semantic_logger, which removes Active Job's reader; only Action
Dispatch's is left. Each job still runs three Active Job handlers (enqueue, start, finish) that build a payload which `notify` then drops. They take about 63,500 instructions. The log
level makes no difference here. In an app with Rails' own log subscribers the same happens when the level is above `info`.

**The fix is already open: #58957 (not ours) skips a handler when nobody reads its event.** Applied to this main it saves 21,600 instructions (−1.0%) in the
interpreter and 1.3% under YJIT, and 20 objects. It recovers a third, because it asks every reader twice per event, which takes `silenced?` from about 5,000 to 33,000 instructions. Asking once
per event would save more, but a reader or log level can change between an event's start and its end. We propose nothing of our own.

## Two small fixes, prototyped and not proposed

Both are on local branches on `e0ab9a5c59`, both spots are unchanged on Rails main `3ffd22f13e`, and a search found no open PR for either.

**Decision (coordinator, 2027-01-01): no queue item for either.** In time the lease patch saves about 0.05 µs per call under YJIT: `lease_connection` −8%
(all four pairs faster, −3% to −14%) and `with_connection` −8% (−6% to −9%). `find` (pairs from −4.0% to +1.5%) and `transaction` (−7.8% to +1.2%) show no clear change,
and in the interpreter `find` was slower in all four pairs (+0.4% to +3.3%). `post_ids` saves 4 objects per call. Four alternating runs a side, no separate A/A
([script](../../bench/upstream/rails82_cost/lease-time.sh), [output](../../bench/upstream/rails82_cost/lease-time.tsv)).

**Connection lease: every query asks who owns the connection.** #60924 compares `connection.owner != context` on each read of the lease. That calls `BasicObject#!=`, which
calls `==`. Against its parent the merge costs +8.5% on `lease_connection`, +7.7% on `with_connection` and +1.0% on `find` (YJIT, two runs, 0.1 points apart); main's whole
rise over 8.1 is +10.6% and +8.2%. An owner is a Thread or a Fiber, and `==` is identity for both, so `equal?` gives the same answer:

| [lease-owner.patch](../../bench/upstream/rails82_cost/lease-owner.patch), against main | YJIT | Interpreter |
| --- | ---: | ---: |
| `lease_connection` | −6.4% | +0.6% |
| `with_connection` | −5.7% | +0.5% |
| `transaction` | −1.5% | +0.2% |
| `find` | −0.75% | +0.1% |

Active Record's SQLite suite passes (11,802 tests), and [the probe](../../bench/upstream/rails82_cost/lease_owner.rb) gives the same answers in 50 cases of threads, fibers, pinning,
unpinning, reaping and forking. On #60924's parent the same probe shows the bug that #60924 fixed.

**`author.post_ids` copies its relation for nothing.** #61262 reads the ids through `pluck_from_records`, which calls `except(:includes)` even when nothing is included. Against its
parent that costs +4.5% and 5 objects (interpreter). [collection-ids.patch](../../bench/upstream/rails82_cost/collection-ids.patch) plucks directly in that case: −4.1% to −4.8% under YJIT, −3.2% in
the interpreter, 4 objects less; `has_many through ids` −2.8% to −3.3%. Active Record's SQLite suite passes, and ids, sizes and SQL are the same in all 330 cases of
[the probe](../../bench/upstream/rails82_cost/collection_ids.rb) (30 association shapes, 11 ways to call).

## Increases per call, and what causes them

239 calls, all flat: under YJIT 36 rose by more than 1% and 193 fell, median −15.0%. In the interpreter 74 rose and 139 fell, median −4.7%. The coordinating thread measured the time on another
machine at log level `info` ([script](../../bench/upstream/rails82_cost/time82.rb), [timings](../../bench/upstream/rails82_cost/time82.tsv)):
main `1b3b4d07d9` against 8.1.4.1, SQLite, best of 40 blocks, two interleaved runs a side.

| Call | Instructions, YJIT | Time, YJIT | Cause, and its price against its parent | Verdict |
| --- | ---: | ---: | --- | --- |
| `transaction` | +47% | +74%, 2.2 → 3.8 µs | #60621 (+14.5%), #60594 (+6.7%), #60608 (+6.7%) | Deliberate: concurrent use, interrupts, lost MySQL transactions |
| `id` | +52% | +6%, 77 → 81 ns | #59141, +16.8% under YJIT | **No fix needed**; generated readers such as `title` are about 20% faster |
| job `perform_later` | +23% | +19% | #55900, +47%, +31 objects, partly recovered since | Deliberate: structured events |
| mail `deliver_later` | +24% | +16% | the same | Deliberate |
| `eager_load` + limit, ordered by a joined table | +22% | +31%, 586 → 769 µs | #61076, +29%, +92 objects | Correctness: the limit counted joined rows |
| `lease_connection`, `with_connection` | +11%, +8% | +24%, +18% | #60924, +8.5%, +7.7% | Correctness; prototype above |
| `button_to`, with params | +8%, +13% | +11%, – | #50312, with params +44%; without, +3% in one run and +48% in the other | Known, in the [ledger](contributions.md) |
| `dom_id` | +8% | +21%, 1.0 → 1.3 µs | #58437, +4.1% | Ractor preparation |
| `dup` | +10% | +4% | #59141 +26% to +31%; #61248 +3.9% (interpreter) | The second resets counter caches, a fix |
| Marshal dump and load | +6% | +9% | #59141, +19% | Part of the new attribute storage |
| `eager_load.maximum`, `distinct.pluck` | +8%, +6% | +13%, +13% | many steps: #61219, #61258, #61209, #61302, #58479 | The query no longer joins; SQLite in memory doesn't show that gain |
| `to_query` | +8% | +16% | #57500, +7.1%, 1 object | Fix for an empty hash in an array |
| `disable_joins` ids | +7% | – | #59120, +3.8%, +19 objects | Refactoring of how association keys are read |
| `joins(a: :b).to_sql` | +6% | – | #58479, +6.1% | Feature: types can change a comparison |
| `update` with nothing changed | +5% | +11% | Not priced; #59141 costs `update` 5.9% (interpreter) | New attribute storage |
| `select_all` | +3% | +9% | #55897, #58049, #60621, #59822 | Query intent and deadlines |
| `ids`, `has_many` ids | +2%, +4% | +2%, – | #58259, +4.3%, +7.7% | Deliberate: `ids` uses `pluck` again |
| `author.post_ids` | +0.5% | +7% | #61262, +4.5% (interpreter) | Fix for repeated ids; prototype above |

Prices are YJIT with two runs unless marked. `transaction` is priced in the interpreter: under YJIT two of its merges gave −51% to +322% from run to run, so no YJIT price is claimed. In time,
`left_joins.count`, `has_many.build` and `joins` through an association also take 4% to 5% longer, although the last two execute fewer instructions. `find` is 12% faster and loading 20 rows 15%.

## Since census 16: the new costs are correctness fixes

Against census 16's main (`71e53a6a1e`, 128 first-parent commits earlier) the median call is unchanged (+0.01%, interpreter); 15 rose by more than 1% and 16 fell.

| Call | Change | Merges |
| --- | ---: | --- |
| `update_all` with `eager_load` | +6.9% | #61291 (+3.5%), #61224 (+2.4%): decide whether the joins can go |
| `has_many through` push and delete | +5.2% | #61226 (+4.1%, ours), #61256 (+1.0%): delete only the join records in scope |
| `author.post_ids`, through ids | +5.0%, +3.8% | #61262 |
| `eager_load.maximum`, `distinct.pluck`, in a subquery | +4.6%, +3.0%, +3.0% | #61258, #61219; #61302; #61227 |
| `dup` | +3.9% | #61248 |
| `eager_load` with `count` and limit, `pick`, `find`, `count`, `ids` | −54%, −47%, −25%, −22%, −12% | they skip the joins now; not bisected |

#61207, which makes `joins` respect a scope that filters on its own outer join, adds 2 objects to nearly every call that joins.

## Largest improvements

| Call, YJIT | 8.1 → main | | Call, YJIT | 8.1 → main |
| --- | ---: | --- | --- | ---: |
| `post_path(post)` | −76% | | `params.expect` | −52% |
| `polymorphic_path` | −69% | | `has_many` load | −39% |
| `has_one through` load | −66% | | render a collection | −34% |
| `belongs_to` load | −58% | | `exists?` | −33% |

## What is missing

* **casa's `GET case contacts` under YJIT can't be measured.** The filterrific gem calls `attr_accessor` for every filter on each request. That redefines methods, so YJIT throws
  away and compiles about 15 blocks per request, on both versions and in every window. Its windows show −16%, which is not counted.
* **Time for the `post_ids` prototype.** On the measuring machine the same version differed by up to 32% between its own two runs. The time of a whole request was not measured with a control either.
* About 25,000 of the 101,000 extra instructions of `UploadNamesFileJob` are not assigned to a merge; the steps are too small.
* #58957 was measured on rubygems.org's two jobs only, and its tests were not run on this main.
* RIN1 and both prototypes ran Rails' tests on SQLite and Ruby 4.1.0 only. Neither prototype is a queue item.
* Merge prices marked interpreter come from one or two runs a side and say nothing about YJIT. Improvements were not bisected.
* Campfire, Fizzy and Flow don't run on 8.1; codetriage and Chatwoot don't boot on this main.
* Two incidents cost runs, and none of their output is used: the orb ran out of memory several times, and a walk started inside a Rails checkout mixed two versions. The runner now refuses that.

Raw runs: [`runs-2027-01-01.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/903d72ee80a342b842cc04b3d10ddcc2c674630e/bench/upstream/rails82_cost/runs-2027-01-01.tar.xz) (27 MB).
hackatime, casa and rubygems.org under YJIT and `UploadNamesFileJob`: [`gaps-2027-01-01.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/df96143121d8f5b99faad2f07ef3b1a10518397c/bench/upstream/rails82_cost/gaps-2027-01-01.tar.xz) (10 MB),
measured on 16 vCPUs of the same type. Response bodies are left out, because they hold the test databases' tokens.
