# Census 15: two costs on Rails main and one small patch

**Keep the connection checks. Investigate repeated work in attribute generation.** Rails main takes 1.20% more
interpreter instructions for a blog JSON update. The concurrent-use check also shows up on two Writebook file
requests. Separately, sharing attribute methods by slot saves compiled code but costs 0.92–1.75% of a worker's
first request plus first cycle in the three apps measured. These are instruction counts, not latency.

Only [AIP1](../../bench/upstream/pr-queue/items/AIP1.md) cleared the build threshold. It removes a second lookup per
column, saving 0.79% of a rendered JSON request and 1.6–3.3% of a ten-row query including conversion to hashes.
Opus approved the exact head. I would show it to Thomas, with the caveat that neither timing experiment resolved a
gain. No submission, Rails push or upstream comment.

## The comparison uses two independent runs on each side

[November 30](rails-main-census-2026-11-30.md)'s `439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7` to
[`e83516d0b137`](https://github.com/rails/rails/commit/e83516d0b1378f4c3dab39bc9ef173344f2a3186), 1,055 commits
(468 first-parent). Same eight apps, 71 operations: 34 HTML, 15 JSON, 14 form, two Turbo, four jobs and two mailers.
Ruby 4.0.10 `a704b7cd95`, fixed census 14 heap, patched Callgrind 3.19, 200 warmups, ten measured operations, extra
warm windows for JIT. Intel Xeon 2.60 GHz, 16 vCPUs. Separate app groups ran concurrently. `script/census` measured
objects separately. Non-Rails lock sections matched within each app, including the isolated merge comparisons.

[Replay and labels](../../bench/upstream/census15/README.md) · [comparison script](../../bench/upstream/census15/compare.rb).
Each operation has equal weight. Compare the means of the two runs per arm, using the median of the GC-enabled
windows within each allocation run. A/A is the larger within-arm spread; both percentages use the old mean. Count
a signal only if the ranges do not overlap and the change exceeds A/A. This screens for noise, not statistical
significance. A JIT instruction comparison requires all four measured windows to be flat.

The interpreter median fell **0.276%**. Fourteen operations fell more than 1% outside A/A and two rose. Discount
one apparent saving: Writebook `GET book` (−19.32%, A/A 12.31%) spent 7.05M and 3.52M in collection rendering
on the old pin and had no such samples on main. The cache did different work. The other thirteen decreases stand
as leads. The second increase, Redprints proposal PATCH (+1.03%, A/A 0.89%), barely separates. Neither #60621
(+1.19%, A/A 3.01%) nor #59822 (+0.18%, A/A 2.36%) separates on that form.

| App | Operations | Median interpreter Ir change | Median objects, interpreter / YJIT | Flat YJIT operations |
| --- | ---: | ---: | ---: | ---: |
| Blog | 10 | −0.085% | −29.5 / −29.7 | 2 |
| Casa | 10 | −0.115% | −215.6 / −217.1 | 0 |
| CodeTriage | 7 | −0.381% | −25.9 / −24.7 | 0 |
| Hackatime | 12 | −0.193% | −69.2 / −70.1 | 0 |
| PingCRM | 8 | −0.939% | −28.0 / −28.4 | 3 |
| React starter | 8 | −0.277% | −17.1 / −15.1 | 1 |
| Redprints | 8 | +0.019% | −21.2 / −20.8 | 1 |
| Writebook | 8 | −0.394% | −85.6 / −85.4 | 1 |
| All | 71 | −0.276% | −36.2 / −35.5 | 8 |

YJIT's eight comparable operations all used fewer instructions (median −0.925%). Only Redprints invalid POST
(−9.89%), PingCRM invalid POST (−2.30%) and contact PUT (−1.25%) moved over 1%. **No YJIT conclusion for the
other 63.** Allocations fell by more than one object outside A/A in 70 interpreter and 68 YJIT operations.
All 568 stable CPU windows reported zero GCs, dropped samples and truncated stacks. An old-pin blog Valgrind
process crashed before producing a result. `meta.repair` covers that missing process. Hackatime's snapshot
didn't enqueue the rollup job during workload discovery, so all four YJIT job windows ran separately (`--only`,
`hackatime-rollup-yjit.json`); neither main window was flat. No rejected JIT result was replaced. `meta.wbfix`
supersedes the two main Writebook interpreter runs from before the heap settings passed the environment filter.

## Master ZJIT allocated less, but none of the mixes settled

Ruby `cfdfa07f787008ee7bcba53d7532694a820d2c56` with YJIT and ZJIT, the same two Rails revisions and A/A on
both. CodeTriage's bluecloth 2.2.0 fails to build against master's C API. Across the remaining 64 operations, median
objects changed by −39.5 interpreter, −38.0 YJIT and −38.2 ZJIT. Under ZJIT 63 fell by more than one object beyond
A/A; the Redprints mailer stayed level. All 28 ZJIT Callgrind mixes failed the compilation gate after 15 warm
windows. No instruction or speed claim from those runs.

In separate stats runs Hackatime side exits fell from 55.86 to 28.97 per operation, mostly `exit_guard_super_method_entry`
(25.75 → 0.59). Casa megamorphic fallback sends rose from 4,483 to 5,103 per operation. The twins agree to within
0.02 exits and 0.01 sends respectively. These are VM diagnostics, not a case for working around dispatch in Rails.

## The write regression also appears on disk requests

Each row below compares a merge with its first parent, both with twins. Deltas from different parents do not add.
The full-pin blog PATCH rose from 4.724M to 4.781M instructions (+1.201%, A/A 0.051%). Its HTML redirect rose
0.85% (0.23%). Hackatime heartbeat rose 0.18% (0.10%); Casa case JSON PATCH stayed inside A/A.

| Change and isolated operation | Parent → merge | Change | A/A |
| --- | --- | ---: | ---: |
| #60621 concurrent connection use, blog PATCH JSON | `bdc5ca5435` → `0d690b5060` | +1.262% | 0.709% |
| Same, Writebook disk GET picture / cover | same | +1.370% / +1.253% | 0.102% / 0.119% |
| #59822 executor deadlines, blog PATCH JSON | `bc248ac993` → `9fd9f601e0` | +0.549% | 0.301% |
| #60644 interrupt masks, same PATCH (unresolved) | `6fa15bd562` → `05c91b1d7f` | −4.041% | 7.267% |
| #60685 attribute slots, same warm PATCH | `cf898c1cb6` → `366f37fa3a` | +3.953% | 7.338% |
| #60071 validation messages (EM1), blog invalid POST | `cf89def2e9` → `c9e72bd142` | −7.183% | 0.266% |
| #50754 dynamic transformations, static `:large` path | `8936a6e8b6` → `0850e566de` | +3.106% | 0.154% |
| #58121 WebSocket server, Writebook subscribe | `96a9114192` → `ebbf2138c1` | −1.619% | 8.852% |
| #59717 event source location, cover download | `894c4d6b72` → `4b53e086dc` | +0.256% | 0.078% |

The disk GETs rose 1.13% and 1.05% over the full range. A cover download by itself rose 3.58% while a picture
download fell 0.35%; #59717 alone does not explain it. Cable subscribe rose 1.03% in Writebook (0.03% A/A);
neither #58121 nor #60621 separated there. Blog subscribe stayed inside A/A. These are in-process connections and
local disk fixtures, not network timings. The explicit-hash variant control was noisy at #50754 (+8.63% against
17.14% A/A). Do not infer that all variants regressed.

**Savings:** invalid posts fell 7.40% on blog and 8.99% on Redprints. EM1's isolated PATCH control stayed inside
A/A. Hackatime's dashboard refresh job fell 3.15% (0.055% A/A); `Time#change` self samples fell from about 4.50M
to 2.22M and Rational allocations in `time/calculations.rb` from 1,677 to about 459, consistent with #60484.
No isolated attribution for that job. CodeTriage's mail job rose 0.43%, React's verification delivery fell 0.38%
and Redprints' proposal delivery stayed inside A/A. On the extra blog pages the 100-row HTML index fell 0.55%,
Jbuilder fell 0.26%, and the nested JSON API and customer save stayed inside A/A.

## Ranked by what a change could remove

Prices below are interpreter instructions. A sampled method share is a ceiling for eliminating its own work, not
the saving from a patch. I searched open and closed Rails PRs, open file overlaps, the queue and the contribution
ledger. No independent second change combined a meaningful price, exact behavior and a simple implementation.

1. **Walk the column map once (AIP1).** Before editing Rails, the traversal model saved about 1,692 instructions
   for five columns and 2,044 for six. The CE2 query returned 100 articles and 199 comments, so 576k out of 65.36M
   (0.88%). #59800, #59833 and #59963 already streamline names and hashes. #60016 (L6) was closed; this leaves
   individual lookups alone. #60777 concerns dirty tracking. No competing open implementation found.
2. **Worker slot eligibility.** 0.77–1.49% of the first request plus cycle, once per worker. See AMD1 below.
3. **Connection guards.** The 1.26% PATCH increase is the cost of the whole change, not removable overhead.
   `ConcurrentUseCheck#synchronize` itself sampled at 0.31% on main; its inclusive cost counts the queries it
   protects. #60621, #60644, #60654 and #60674 protect ownership and interrupt masks. #59822 propagates deadlines
   through blocking calls. No safe bypass. IES1 and PGQ1 already document the problem with removing state reads
   or crossing reconnect boundaries.
4. **Bulk writes and mail.** Hackatime `InsertAll::Builder#values_list` covers 44.6% of the job including casts,
   quoting and SQL generation. Only 0.72% sits on the inner `each_with_index` line, including iteration itself.
   Keep the visitor's ordered calls and adapter conversions (#56855, closed #52228 and #47187). No replacement for
   `Time#change` while #60473 and #59420 address precision and offsets. `view_assigns` is just 0.73% and 0.64% of
   the two mailers before doing any required work (#56621, #59197). A loop rewrite saves only a fraction.
5. **Static named variants.** About 13k extra instructions to build one path (433k → 446k, two extra objects),
   0.027% of the 49.5M picture editor, which itself fell 0.52%. #50754 allows record-dependent transformations.
   A static fast path would have to preserve association reads and dynamic options. Leave it alone.

Other large samples are poor Rails targets. `Hash#extract!` is 9.07% of PingCRM's Inertia dashboard (configuration
binding, H1/#59614 already merged); deleting keys unconditionally changes frozen hashes and overrides. PostgreSQL
`cast_result` reaches 6.51% of contact edit (#59558, #59560, closed #60776); no new cache. JSON escaping is 4.51%
and 6.36% of the blog and Writebook broadcast jobs. Almost all samples are native. Rails already switches from the
Ruby 4.0 fallback to `String#tr!` with a Hash on master (#59584, #58746, ruby/ruby#18647). Prefer Ruby work here.

## AIP1 saves instructions on one of six pages

[Patch](../../bench/upstream/census15/AIP1.patch) `c03e56c62a0b2e23445c2878713d1520119e6f36` yields name and slot
together. It uses the existing frozen maps, including nested extra columns. The maps are disjoint; traversal still
visits model names first, checks partial selections and takes the same snapshot before yielding for database values.

| Ruby 4.0.10 interpreter | Base | Head | Change | A/A |
| --- | ---: | ---: | ---: | ---: |
| SQLite select ten rows + `as_json` | 1,307,264 | 1,285,965 | −1.6% | 0.02% |
| Same + `map(&:attributes)` | 989,107 | 956,217 | −3.3% | 0.02% |
| Blog GET, articles and comments rendered as JSON | 65.36M | 64.84M | −0.791% | 0.025% |

The query benchmark uses `script/upstream-bench`'s two bases and one candidate. Objects stayed at 213 and 134.
Interpreter ips stayed inside A/A. On master ZJIT, 30 rounds on core 15 with flat counters: +0.4% [−1.3%, +3.4%]
and −1.4% [−4.4%, +0.2%] in thread CPU time, A/A intervals [−4.3%, +1.0%] and [−3.6%, +0.8%]. Neither resolves
a change. On the identical tree before the message amendment (`60a261df8b`), YJIT `attributes` used 4.0% fewer
instructions (0.07% A/A); `as_json` compiled 20 more blocks in one base window, excluded. The exact-head YJIT
page comparison also failed the gate (+8 blocks on one base, +23 on one candidate). The first attempt selected
no workload because its name contains a comma. `pair/pairy` contains the measured runs after fixing the selector.

Active Model: 1,313 tests. Active Record SQLite: 10,766, 60 skips. No errors or failures. Both ran on tree
`27d7d1879d202769e238989e747164df6b3a25ab`, unchanged in the signed commit. [Differential](../../bench/upstream/census15/reentrant.rb):
78 matching rows including partial and aliased selects, writes during type conversion, frozen records and Marshal.
One Opus 5.5 review on the exact signed head: approve, required table wording adopted verbatim. Independent probe
matched 82 rows and detected reversed map order. The queue stays `built` pending Thomas's own review.

## AMD1 should stay parked, but the slot check deserves another look

`git apply --check` rejects the [November patch](../../bench/upstream/attr_methods/candidate.patch) at
`attribute_methods.rb:375`. Proxy namespaces now include target and parameters in a frozen array. Sharing by slot
(#60685, then writers in #60687) also changed where the work happens. The old interpolation still changes encoding
or raises for some inputs. **Do not extrapolate the old 11% micro result.**

Fork after app boot, before any model has generated methods. Measure `/` and then one pass of the non-job, non-mailer
workloads including setup in the worker. Millions of interpreter instructions on today's main, mean of two workers:

| App | Models generated | First GET | GET + cycle | AM generation inclusive | `method_name` self | `compilable_by_slot?` inclusive |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Blog | 2 | 105.58 | 207.96 | 18.60 | 1.89 (0.91%) | 1.60 (0.77%) |
| React starter | 2 | 57.18 | 181.67 | 21.36 | 2.33 (1.28%) | 1.87 (1.03%) |
| Writebook | 13 | 102.79 | 884.63 | 115.47 | 16.41 (1.85%) | 13.15 (1.49%) |

The last two columns overlap. The second cycle has no comparable generation cost. On the full pins Writebook's
first GET grew 6.33% (0.84% A/A), GET plus cycle 1.90% (1.74% A/A). Blog and React full-cycle changes stayed
inside A/A. Isolating #60685, Writebook grew 8.06M (+0.92%, 0.11% A/A), including 7.11M more in generation.
Blog and React had cold Bootsnap compilation in the first runs on both arms. Those comparisons were inconclusive.
A separate four-process comparison with populated disk caches and fresh workers found +3.57M (+1.75%, A/A 0.015%)
and +3.07M (+1.71%, A/A 0.09%) respectively. Blog pays on its first GET; React generates neither model until later.

Keep the memory saving. The best follow-up is to avoid repeating the same `_slot_0` format and two regexp tests
per attribute. Moving them to pattern creation can raise earlier for malformed `%` affixes, even for patterns that
never use slots. A mutable cache conflicts with frozen shareable patterns (#57917). Moving just the argument string
inside the existing cache-miss block could remove at most 2.31M on Writebook (0.26% before misses). No exact,
simple replacement priced high enough to build. These are worker costs, not a measured AMD1 saving or a time claim.

## Raw runs

Verified against the [manifest](../../data.tsv) after upload:
[stable](https://github.com/thomasklemm/lowrail-data/blob/6106760981a368a9a5a02f4c843b993a38e48f18/bench/upstream/census15/stable-20261222.tar.xz),
[master](https://github.com/thomasklemm/lowrail-data/blob/6106760981a368a9a5a02f4c843b993a38e48f18/bench/upstream/census15/master-20261222.tar.xz),
[additional pages, workers and merge pairs](https://github.com/thomasklemm/lowrail-data/blob/6106760981a368a9a5a02f4c843b993a38e48f18/bench/upstream/census15/extra-20261222.tar.xz),
[AIP1](https://github.com/thomasklemm/lowrail-data/blob/6106760981a368a9a5a02f4c843b993a38e48f18/bench/upstream/census15/pair-20261222.tar.xz).
