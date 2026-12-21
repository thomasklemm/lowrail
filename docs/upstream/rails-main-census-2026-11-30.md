# Rails-main census 14: main 439aad5ac9 after QCK1 (2026-11-30)

A fresh census of census 12's 8 apps and 71 workloads on Rails main
[`439aad5ac9`](https://github.com/rails/rails/commit/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7) (2026-11-30, includes
QCK1 as rails/rails#60043 and ASC1 as #60024), against census 12's main
[`088fc0cf61`](https://github.com/rails/rails/commit/088fc0cf61e4ba0c7987decafacc69adb3e22eec) on the same Ruby.
63 first-parent commits lie between them, 9 of them ours. Ruby 4.0.10 (`a704b7cd95`, the DECISIONS pin) for the
interpreter and YJIT; the ZJIT pass ran on Ruby master `0d399335b7` in its own thread (below). Nothing was built,
queued for opening or posted upstream.

**Result.**

* **Main against census 12's main, same pin:** median **−1.15%** interpreted instructions per request (second run
  −1.16%), 43 of 71 workloads faster beyond 1%, none slower; objects **−20.8** per request (YJIT −19.7), 68 of 71
  lower. Under YJIT, counting only
  JIT-flat windows, **−0.91%** (25 workloads flat in all three labels; −0.80% over 32 against the second run), 11
  faster beyond 1%, none slower.
* **What our merged work moved:** query-cache key hashing fell from 1.09% to 0.68% of the average request (QCK1 with
  #59518's memoized `QueryAttribute#hash`), about 0.45% of all instructions net; connection lookup 0.82% → 0.78%
  (ASC1). The largest allocation drop is not ours: amatsuda's #59369 (`Symbol#to_s` returns the interned String) and
  rafaelfranca's follow-up `f5e35938a2` remove about 10 Strings per request in i18n, 5 in hashie and 4 in Active Record,
  and trim tag attribute building from 2.41% to 2.30%.
* **New leads** (not priced): validation error messages walk an I18n default chain with about 7 thrown misses per
  message (49% of blog's invalid-form request, unowned); cookie writes symbolize the options Hash twice (unowned);
  Arel's `Composite` collector changes shape and its readers are the top ZJIT fallback site in every app, which
  k0kubun's headline8 already fixes on the VM side, so a Rails shape stands only with its own win on 4.0.10.
* **Held items:** another look for TO1, OO1 and (conditionally) DT1; TWZ1 and CIR1 stay held; TE1, FH2, LBL1, MK1,
  PT1, CB1, PI3, PM1b and DV1 dropped. Reasons are in each item's note.

## Pins and method

* Census 12's method unchanged: `script/cpu-census` (census 8's patched Valgrind 3.19.0, rebuilt here into
  `/opt/c8-valgrind`), `script/census` for allocations, fixed heap
  ([`heap.sh`](../../bench/upstream/census14/heap.sh)), one label at a time on one a1.xxlarge orb (Intel Xeon @
  2.60GHz, 16 vCPUs), `--jobs 4` across apps. Setup [`setup.sh`](../../bench/upstream/census14/setup.sh), runs
  [`run_census.sh`](../../bench/upstream/census14/run_census.sh). Every label passes `--ruby 4.0.10` explicitly (the
  tools default to 4.0.9).
* Labels: `c14m`/`c14m2` main (A/A), `c14c12` census 12's main; `a14m`/`a14m2`, `a14c12` the allocation labels
  (interpreter and YJIT). Census 12's numbers ran on 4.0.9, so they are context only; every comparison here is on
  4.0.10.
* Reports: [`clusters.rb`](../../bench/upstream/census14/clusters.rb) (census 12's clusters plus one per held item and
  the new leads), census 12's `hot.rb`, `net.rb`, `callers.rb` and `compact.rb`;
  [`stacks.sh`](../../bench/upstream/census14/stacks.sh) for sampled callers. Outputs, compact label copies and the
  allocation receipts are in [data/rails-main-census-14](data/rails-main-census-14/).

## Census (CPU and allocations)

Interpreter instructions per request, main against census 12's main
([output](data/rails-main-census-14/cpu-c12-main.txt), [A/A](data/rails-main-census-14/cpu-aa-main.txt)):

| App | Workloads | Main vs c12 main, median (range) | Second run median |
| --- | ---: | --- | --- |
| blog | 10 | −1.76% (−3.64% … −1.07%) | −1.68% |
| casa | 10 | −1.20% (−2.36% … −0.01%) | −1.28% |
| codetriage | 7 | −0.90% (−1.41% … −0.40%) | −0.91% |
| hackatime | 12 | −0.57% (−1.68% … +0.28%) | −0.50% |
| pingcrm | 8 | −0.99% (−1.92% … −0.27%) | −0.89% |
| react-starter-kit | 8 | −2.11% (−2.94% … −0.50%) | −2.29% |
| redprints-cfp | 8 | −0.71% (−1.94% … −0.22%) | −0.77% |
| writebook | 8 | −1.19% (−1.82% … −0.47%) | −1.21% |
| **All** | **71** | **−1.15%**; 43 faster, 0 slower beyond 1% | −1.16% |

* **CPU A/A** (`c14m` vs `c14m2`): median +0.01%, p90 |Δ| 0.25%. Two workloads moved beyond 1% between the twins,
  blog `GET articles` (−6.2%) and pingcrm `GET dashboard` (−7.3%), with no GC in either window; their comparisons
  are not counted (the second run's +5.5% / +5.8% maxima against c12 are those two).
* **Allocations** ([vs c12](data/rails-main-census-14/alloc-c12-main.txt), [A/A](data/rails-main-census-14/alloc-aa-main.txt),
  [receipts](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/docs/upstream/data/rails-main-census-14/alloc-receipts.tar.xz)): median −20.8 objects per request interpreted, −19.7
  under YJIT; 68 / 69 of 71 lower, 2 / 1 higher by about 5 objects (blog `POST comment`, hackatime `GET statusbar
  today`, both inside their own A/A). A/A median +0.0 in both modes; SQL unchanged except one casa workload whose
  statement digest changed with the same 11 queries (not attributed; #60058 and #60059 changed STI type conditions in this range). Net by class and
  component ([table](data/rails-main-census-14/alloc-net-by-component-class.txt)): i18n Strings −9.9, hashie
  Strings −4.8, Active Record Strings −4.0 and Arrays −2.9, Action View Strings −2.0; QCK1's `Store::Key` (+7.2)
  replaces the `[sql, binds]` Array one for one.

### YJIT instructions (JIT-flat windows only)

cpu-census's YJIT mode warms each workload until three windows in a row compile nothing and counts a measured window
only if it compiled nothing too ([`jit-gate.tsv`](data/rails-main-census-14/jit-gate.tsv)). Flat windows: `c14m`
31/71, `c14m2` 37/71, `c14c12` 37/71; rejected ones are recorded and were not rerun.

* **YJIT A/A** ([output](data/rails-main-census-14/cpu-yjit-aa-main.txt)): 26 workloads flat in both main runs,
  median +0.02%, p90 |Δ| 0.47%, none beyond 1%.
* **Main vs census 12's main** ([output](data/rails-main-census-14/cpu-c12-main.txt)): 25 workloads flat in all
  three labels, median **−0.91%** (second run −0.80% over 32), 11 faster beyond 1%, none slower. casa, blog and
  writebook have one or two flat workloads each, so per-app YJIT medians are thin.
* **Methods** ([net](data/rails-main-census-14/net-c12-main-yjit.txt)): `QueryCache::Store#compute_if_absent`
  −0.571%, `QueryAttribute#hash` −0.135%, `Attribute#hash` −0.118%, `Type::Value#hash` −0.088%, against `Store::Key#initialize`
  +0.335%: QCK1 and #59518 net about −0.58% of YJIT instructions, a larger share than interpreted (−0.45%). No method
  grew beyond +0.04%.

## What moved because of merged work

Net self instructions by method, main against census 12's main, as % of all census-12-main instructions (A/A is the
same net between the two main runs; [full list](data/rails-main-census-14/net-c12-main-interpreter.txt)):

| Method | Net | A/A | Cause |
| --- | ---: | ---: | --- |
| `QueryCache::Store#compute_if_absent` | −0.331% | −0.002% | QCK1 (#60043): the key is hashed once per lookup |
| `QueryAttribute#hash`, `Type::Value#hash`, `Attribute#hash` | −0.119%, −0.118%, −0.089% | ≤ 0.001% | #59518 (memoized `QueryAttribute#hash`) and QCK1 |
| `QueryCache::Store::Key#initialize` | +0.203% | −0.005% | QCK1's key object, where the hash is now computed |
| `TagBuilder#tag_options`, `#append_tag_option` | −0.079%, −0.072% | 0.000% | `f5e35938a2` (Symbol conversions) after #59369 |
| `Hash#stringify_keys`, `Http::Session#stringify_key` | −0.033%, −0.026% | ≤ 0.001% | same |
| `connection_specification_name`, `LeaseRegistry#lease` | −0.019%, −0.014% | +0.005% | ASC1 (#60024): one pool lookup fewer per cached association load |
| `QueryMethods#fallback_order_values` | +0.024% | −0.001% | #60019 renamed `default_order`; `default_order_values` −0.011% |

The query-cache rows net to about −0.45% of all instructions, which is most of the instruction drop that a method
explains; the rest is spread thin. Our other merged PRs in the range (#60020, #60006, #59671, #60007, #59662,
#60013, #60008) are correctness, docs and test changes with no request cost.

Cluster shares, census 12's main against main (same pin, interpreter, mean / reach ≥ 0.1% of 71 workloads):

| Work | c12 main | main | main (2nd run) |
| --- | --- | --- | --- |
| query cache key hashing | 1.09% / 67 | **0.68% / 67** | 0.66% / 67 |
| AR connection lookup | 0.82% / 66 | 0.78% / 67 | 0.79% / 68 |
| tag attribute building | 2.41% / 41 | 2.30% / 41 | 2.30% / 41 |
| `build_request` `env_config` merge | 0.48% / 50 | 0.38% / 52 | 0.46% / 52 (noisy, A/A +0.036%) |
| all other clusters | | within ±0.03 points | |

## What could go away? (2026-12-19)

The two largest dispatch lines are in the same Arel visitor on the **November 30 pin**, not today's main.
The line 37 ceiling exceeds its own workload's absolute twin spread on 33 of 36 retained workloads, line 35
on 31 of 35 (`check.tsv`, first run as denominator). Neither is a measured saving. Price a concrete change
on a rendered page before building. The original table below still measures total cost.

Reranked the existing 71 interpreter workloads, including both noisy requests, with their original twins.
[Full line reports, calibration and ownership](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/docs/upstream/data/rails-main-census-14/budgets.tar.xz). Percent of whole-operation
Ir, equally weighted, no reach multiplier. `positive` counts retained positive budgets. The [compact labels](data/rails-main-census-14/labels)
drop lines below 20k Ir/op and methods below 5k: missing contributions stay out, so even a ceiling on retained work
can undercount. `NA` means unknown. Don't add rows: scenarios can overlap. Rank **only like-for-like line ceilings**;
estimates from methods or allocations and unsafe diagnostic controls appear separately. The ceiling applies to
retained Ruby samples only, not the complete workload. The threshold hides small sites and favors larger requests.

Maximum and counts below use the first run. `max_workload` names the operation at the peak. `above_aa` counts
ceilings strictly larger than the absolute difference in whole-operation Ir between twins, using the ranked
run as denominator on both sides before rounding. This compares a ceiling with noise, not a fix with a baseline.
The tool pairs sibling CPU labels L and L2 by app, pins and workload, independent of order. Use `--aa FILE` to
choose the twin explicitly. Without a twin, and for non-ceilings, `above_aa` is `NA`.

| Rank | Rails line and hypothesis | Mean / twin % | Max % | Above A/A / positive | Open PR on line |
| ---: | --- | ---: | ---: | ---: | --- |
| 1 | Arel visitor.rb:37 dynamic send | .1417 / .1460 | .6916 | 33/36 | none |
| 2 | Arel visitor.rb:35 dispatch lookup | .1350 / .1337 | .7512 | 31/35 | none |
| 3 | where_clause.rb:8 delegate `empty?` | .1043 / .1062 | .4405 | 29/33 | [amatsuda, #46805](https://github.com/rails/rails/pull/46805) |
| 4 | connection_handling.rb:370 superclass lookup | .0873 / .0888 | .3875 | 28/33 | none |
| 5 | predicate_builder.rb:251 handler search | .0872 / .0839 | .2947 | 34/39 | none |
| 6 | notifications/fanout.rb:200 block forwarding | .0698 / .0697 | .3505 | 19/25 | none |
| 7 | core_ext/erb/util.rb:16 `super` forwarding | .0632 / .0657 | .4093 | 16/25 | none; [TE1](../../bench/upstream/pr-queue/items/TE1.md) dropped over prepends |
| 8 | subscriber.rb:151 dynamic send | .0491 / .0536 | .3625 | 12/16 | none |
| 9 | abstract/database_statements.rb:552 delegate `current_transaction` | .0146 / .0161 | .1648 | 9/13 | amatsuda, #46805 |
| 10 | querying.rb:118 block forwarding | .0133 / .0135 | .3149 | 6/10 | none |

Checked 1,220 open Rails PRs including drafts
at 11:00 UTC, extending the one truncated file list (#54811). `script/census`'s old-side hunk test is approximate
across bases. Reading the patches caught #46805 editing both delegates (the second at old line 327), while
#53487 and #56850's numeric hits edit other methods. A clear line says nothing about work elsewhere.
For a check on rank 3, casa GET dashboard charges 54,909 self Ir, 6 of 67 samples native. Taking 61/67 gives
.2203% of 22,689,739 Ir; the 33 retained contributions average .1043% over all 71. This checks the split,
not a patch: #46805 replaces forwarding with a zero-argument definition, so don't assume exactness.

### What the receipts support

* [Source rules](../../bench/upstream/census14/budgets.rb) read the measured Rails revision. For sends, dispatch
  and handler lookups, delegates, superclass calls and simple block or `super` forwarding, take at most the line's
  Ruby self Ir: subtract its fraction of samples with a C frame on top. Keep callees, including escaping, SQL buffer
  writes, crypto and IO, out. This assumes a stable target or reusable lookup; even a send needs a replacement.
  Custom handlers, changing configuration or overrides can rule out the entire saving. Other lines show self and
  native shares without a guess. Native is a subset of self, not necessarily irreducible in a different design.
* Per-line allocations count objects by class, not reads or lifetimes. Stacks give callers, not arguments, repeated
  identities, result use or feature state. No credit for alleged dead objects, discarded values or duplicate calls
  without another probe. In particular 47%/21% under rotation/commit on a PATCH are caller shares, not self costs.
* On census 14 only, apply four 4.0.10 controls below. These are estimates, **not strict upper bounds**. Mean
  budgets: OO1 .0837%, ACP1 .0543%, MEC1 .0074%, unsafe IES1 diagnostic .0505%. RF1's inclusive subtree is
  counted only in the separate known-wildcard floor replay. No conversion to time.

### Calibration uses the request each record priced

Both columns are first / twin on the named operation, using only retained methods for the old cluster. Compare
the original **all-workload** means separately: IES1 .991%, ACP1 .972%, MEC1 .554%, OO1 .739%. Only OO1 has
an independent whole-page check here. OO1 (#60075) and RF1 (#60072) have since merged.

| Lead and operation | Old % | Budget % | Control or actual result |
| --- | ---: | ---: | --- |
| [IES1](../../bench/upstream/ies1/README.md), blog GET article | .553 / .609 | .0269 / .0342 | `[]` self × 49/874.3, no `.context`. Two projections: first implies 49 reads vs 67 counted later × 49 Ir = .037%, A/A .129%. Deleting the guard breaks unwritten state. |
| [ACP1](../../bench/upstream/acp1/README.md), blog GET articles | .385 / .425 | .0770 / .0722 | 3 Composite allocations × 2,455 Ir (`find0` shape delta). Same study's trace replay 7,034 Ir, .075% vs .100% A/A on a later page pair. Census index A/A itself failed. |
| [MEC1](../../bench/upstream/mec1/README.md), blog GET article | .830 / .803 | .0128 / .0128 | Assume one successful read per primary cookie encryptor, no fallback constructors. Reuses inline control 1,133 Ir, .0129% vs .189% A/A. The price belongs to Rotator, outside the cluster. |
| [RF1](rails-request-floor-2026-11-30.md), wildcard GET /ok | absent in compact c14 | 3.52 / 3.55 | Recounts `Template.validate_formats` inclusive on the separate master floor; YJIT 4.56 / 4.54, ZJIT 4.52 / 4.53. [Actual fix](../../bench/upstream/pr-queue/items/RF1.md): 2.3% fewer YJIT Ir on 4.0.10 minimal JSON, not comparable across actions and pins. |
| [OO1](../../bench/upstream/oo1/v3/request-ir/table.md), writebook GET books | 2.554 / 2.651 | .296 / .301 | [Protected delta](../../bench/upstream/oo1/v2/explore-interp.txt) (5799 − 5080) / (5799 − 1612) of parent line self, capped at Ruby self. Actual −.29% vs .09% A/A with generated logging. |

ACP1's simple query proxy **misses long queries**: .127% for CodeTriage's six-query job vs .444% measured
(221 appends). Use the actual replay when available. Neither allocation proxy counts invocations directly.
RF1 needs the [floor stacks](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/request_floor/floor-runs.tar.xz); ordinary HTML workloads
cannot predict wildcard reach. The floor replay checks the conditional rule, not automatic detection of `Accept`.

From the repo root, with `RAILS` a git checkout containing `439aad5ac9` and `OUT` an empty scratch directory:

```sh
d=docs/upstream/data/rails-main-census-14
tar xf "$d/alloc-receipts.tar.xz" -C "$OUT"
tar xf bench/upstream/request_floor/floor-runs.tar.xz -C "$OUT" master
for t in '' 2; do
  script/census rank --out "$OUT" --label "a14m$t" --rails "$RAILS" --avoidable "$d/labels/c14m$t-interpreter.json.gz" --tsv > "$OUT/rank$t.tsv"
done
ruby bench/upstream/census14/calibrate.rb "$d/labels" "$OUT" "$OUT/master" > "$OUT/calibration.tsv"
```

## Hot work on main

Self instructions on main (`c14m`, interpreter) as a share of each whole workload, averaged over all 71; reach counts
workloads where the work costs at least 0.1%; score = mean × reach / 71. Census 12 (4.0.9, main `088fc0cf61`) and the
8.2 round (`r13m`, 4 apps) for comparison. YJIT columns use the JIT-flat workloads of `c14m`
([clusters](data/rails-main-census-14/clusters-c14m-yjit.txt)). Callers from sampled stacks on blog
([callers/](data/rails-main-census-14/callers/)); open PRs on the hot lines from `cpu-census prs`
([list](data/rails-main-census-14/open-prs-on-hot-lines.txt), 1,255 open PRs fetched 17:15 UTC).

| # | Work | Main: mean / reach / max | YJIT mean / reach | Census 12 | Owner |
| ---: | --- | --- | --- | --- | --- |
| 1 | Notifications fan-out | 2.07% / 69 / 6.8% codetriage `GET home` | 0.99% / 30 | 2.07% / 70 | open #58957 (linyiru, updated 11-28) |
| 2 | I18n gem, all callers | 2.43% / 66 / 50.7% blog `POST article invalid` | 2.02% / 22 | not clustered | gem; Rails callers below (lead B) |
| 3 | Tag attribute building | 2.30% / 41 / 10.8% blog `GET article` | 1.25% / 13 | 2.43% / 41 | open #57999 (ikraamg, on these lines); TO1 held |
| 4 | `IsolatedExecutionState.[]` | 0.99% / 68 / 1.9% | 0.74% / 29 | 1.01% / 68 | none |
| 5 | Arel collectors (`Composite`, `PlainString`) | 0.97% / 57 / 3.4% codetriage job | 0.39% / 23 | not clustered | none on the ivars (lead A) |
| 6 | AR connection lookup | 0.78% / 67 / 1.9% | 0.44% / 29 | 0.81% / 68 | ASC1 merged; 7 open PRs on the file, none on cost |
| 7 | CSRF token masking | 0.77% / 52 / 3.4% blog `GET article` | 0.87% / 22 | 0.76% / 52 | by design (#59430 HMAC) |
| 8 | InheritableOptions parent reads | 0.74% / 62 / 2.6% writebook `GET books` | 0.68% / 26 | 0.73% / 62 | OO1 (held, ours) |
| 9 | Query-cache key hashing | 0.68% / 67 / 1.4% casa `GET dashboard` | 0.89% / 29 | 1.09% / 67 | QCK1 merged |
| 10 | MessageEncryptor (setup, reads and writes) | 0.55% / 56 / 1.5% blog `PATCH article` | 0.84% / 26 | — | [MEC1](../../bench/upstream/mec1/README.md): `Rotator#read_message` 47% and `commit` 21% are PATCH callers, not self costs; #59086 covers setup |
| 11 | Parameter filtering | 0.51% / 56 / 3.9% hackatime | 0.72% / 29 | 0.50% / 58 | open #58958 (line 196) |
| 12 | `build_request` `env_config` merge | 0.38% / 52 / 2.7% | 0.26% / 23 | 0.35% / 48 | dropped 11-27 (env contract) |
| 13 | `Hash#symbolize_keys!` (cookie writes) | 0.32% / 59 / 0.8% | 0.59% / 27 | 0.32% / 56 | none (lead C) |
| — | inertia_rails config (gem) | 0.99% / 29 / 9.0% | 1.63% / 18 | 0.99% / 32 | fixed in inertia_rails 3.23 |

Single methods outside the clusters: `String#blank?` 0.66% / 56 (mostly the tag path), PostgreSQL `cast_result` 0.89%
in the 4 PostgreSQL apps (max 6.3%), `Time#change` 0.40% (hackatime's rollup job), and `ActiveSupport::ClassAttribute`'s
owner proc (`class_attribute.rb:12`, 0.16% / 55): every `class_attribute` read on main calls the `Ractor.shareable_proc`
that jhawthorn's Ractor-safe implementation (`9d4f4fa60c`, 2026-03, unreleased) defines, a deliberate design whose
cost its commit names ("within 10%"); not a lead.

Shares are ceilings, not savings: no row has a measured avoidable price in this round.

## New leads, with ownership

Ownership for each: `cpu-census prs` (open PRs by file and hunk), `gh search prs/issues` on rails/rails by keyword,
and our 190 queue items by method.

**A. Arel `Composite` collector ivars (ZJIT-owned; a Rails shape only with a win on the pin).**
`Arel::Collectors::Composite` reads `left` and `right` through private `attr_reader`s, and `cacheable_query` sets
`retryable=` without `preparable=`, so instances take two shapes and the readers fall back. On master × ZJIT it is the
top Rails fallback site in all 7 apps (about 253k trace samples per run, `getivar_fallback_no_profile_missing_ic`).
ZJIT thread micro, Ir per query: ZJIT 11,037 against YJIT's 8,028 (+37%). k0kubun's `zjit-headline8` brings it to 6,933
(`97593c40ff`, `a4d4def912`; tekknolagi's ruby/ruby#18616 is open), so **the ZJIT side is owned**. Setting both ivars in
`initialize` gives −8% interpreted (25,208 → 23,191), flat under YJIT (8,028 → 7,991) and −28% under master ZJIT. A Rails
change made for ZJIT needs a win of its own on 4.0.10 (DECISIONS), so this is a candidate only if a 4.0.10 interpreter
micro with A/A and a request-level measurement show it. No open rails/rails PR touches these ivars; #57694 (Saidbek)
only adds `add_bind_param`. Cluster 5 above (0.97% mean) is its ceiling, not its price.

**B. Validation error messages (`ActiveModel::Error.generate_message`).** Inclusive 48.9% of blog `POST article
invalid (422)`, 43.5% redprints-cfp, 15.1% pingcrm, 11.3% react-starter-kit, 6.1% hackatime: every invalid-form
workload (5 apps). Per message ([`count_errors.rb`](../../bench/upstream/census14/count_errors.rb), [output](data/rails-main-census-14/count-errors-blog.txt), blog, 10 messages
per request): one scoped `I18n.translate` with `throw: true` that walks 7.7 lookups on average from i18n's default
chain, 6.6 of them thrown misses, then the unscoped fallback translate, plus `human_attribute_name` and
`model_name.human` lookups. Reach is limited to invalid submissions, so the request share is large but the traffic
share is small. Owner: none on cost; open #58983 (Kutomore, deprecation of attribute translations overriding
`:message`) changes the same method's tail, so a build waits for or coordinates with it. Unpriced.

**C. Cookie writes symbolize the options twice.** `AbstractCookieJar#[]=` calls `options.symbolize_keys!` and passes
the Hash to `CookieJar#[]=`, which symbolizes it again (cookies.rb:539 and :386, each about half of the cluster).
0.32% mean, 59/71 interpreted; 0.59% / 27 under YJIT. Owner: none (no open PR or issue on `symbolize_keys`, the cookie
jar or `transform_keys`). `CookieJar#[]=` is public, so skipping the second call needs an exact shape; small,
unpriced.

**ZJIT-side leads from the ZJIT pass** (`SqlLiteral.new(s, retryable:)` keyword Hash where ZJIT's `opt_new` has no
String branch, `SQLString#initialize(*)`'s empty rest Array, and others) are recorded in the
[ZJIT lead queue](zjit-iseq-leads.md) by that thread; see the next section.

## ZJIT (Ruby master 0d399335b7)

Ruby 4.0.10's `RubyVM::ZJIT.stats` has no `compiled_side_exit_count`, so the JIT-flat gate can't run on it (as in
[rk3/delegate](../../bench/upstream/rk3/delegate/README.md)). The ZJIT pass therefore ran on Ruby master
[`0d399335b7`](https://github.com/ruby/ruby/commit/0d399335b7), release build `--enable-zjit --enable-yjit
optflags=-O3`, the build of the earlier ZJIT records, with interpreter, YJIT and ZJIT on that one binary, in
[its own thread](https://ampcode.com/threads/T-01a22d2a-cf17-70d7-a83b-8a98a2097045) on an a1.xxlarge orb. Rails main
is the same `439aad5ac9`. CodeTriage is a gap there because bluecloth 2.2.0 doesn't build on master. Its record is
[zjit-census-14](zjit-census-14.md) with raw data in `bench/upstream/census14z/`; committed as Lowrail 56acc58152.

* **Stats:** `--zjit-exec-mem-size=512 --zjit-mem-size=1024`, `compile_error_out_of_memory` 0 in all 14 runs; 577
  fallback reasons pass F1's gate (≥ 3 apps, ≤ 5% drift). The top ones reach all 7 apps: polymorphic send fallback,
  `getivar` without a profile, megamorphic sends, not-inlined `Hash#fetch`, block-arg and argument-forwarding sends.
* **Callgrind Ir per operation** (final, both twins; compile, profile and invalidation Ir left out because every JIT
  window failed the JIT-flat gate):

| App | ZJIT / YJIT | ZJIT / interp | YJIT / interp | A/A interp, YJIT, ZJIT |
| --- | ---: | ---: | ---: | --- |
| blog | +7.3% | −43.7% | −47.5% | 3.13%, 1.89%, 5.22% |
| casa | +5.1% | −21.2% | −25.0% | 0.05%, 0.05%, 0.02% |
| hackatime | +11.4% | −36.5% | −43.0% | 0.18%, 0.14%, 0.08% |
| pingcrm | +4.1% | −41.2% | −43.5% | 1.03%, 0.27%, 0.01% |
| react-starter-kit | +3.7% | −36.0% | −38.3% | 3.70%, 0.38%, 0.01% |
| redprints-cfp | +7.5% | −39.5% | −43.7% | 0.34%, 0.27%, 0.24% |
| writebook | +12.2% | −40.9% | −47.4% | 0.01%, 0.01%, 0.04% |

* **Wall time** (final, [zjit-census-14](zjit-census-14.md); a1.xxlarge, Intel Xeon @ 2.60GHz, 4 pinned lanes, 0.5 s
  windows, JIT-flat windows only, 95% bootstrap, 5–6 rounds; casa 4 rounds and ungated because YJIT compiles in every
  window). Four A/A cells fail (bold); twin a always runs before twin b in a round, so A/A includes drift within a
  round, and each ratio should be read ± its A/A.

| App | ZJIT / YJIT | ZJIT / interp | A/A interp, YJIT, ZJIT |
| --- | --- | ---: | --- |
| blog | +9.9% [+7.6, +13.7] | −59.2% | +0.4%, −0.1%, +3.4% |
| hackatime | +6.8% [+3.4, +10.2] | −27.4% | −0.3%, −0.7%, +0.9% |
| pingcrm | +7.2% [+4.9, +9.2] | −38.6% | −5.5%, **−7.7%**, +3.5% |
| react-starter-kit | +9.6% [+6.6, +13.0] | −37.8% | +1.6%, −1.6%, +0.7% |
| redprints-cfp | +12.4% [+6.4, +18.4] | −42.2% | −3.2%, −2.1%, −0.0% |
| writebook | +14.7% [+11.6, +17.8] | −38.2% | **+5.3%**, −4.5%, **−3.6%** |
| casa (ungated) | +3.2% [+1.6, +5.8] | −24.6% | **−3.7%**, −1.4%, +0.9% |

**Where ZJIT does worse than YJIT on Rails paths, and why** (sampled fallback traces, all 7 apps):

| Rails site | Why | Owner |
| --- | --- | --- |
| `Arel::Collectors::Composite#<<` (top site) | `getivar` fallback: two shapes, private readers | headline8 `97593c40ff`, `a4d4def912`; ruby/ruby#18616 open (lead A for the Rails side) |
| `Arel::Visitors::Visitor#visit` | `send` dispatch not optimized | ruby/ruby#19583, headline8 `6284486204` |
| `Relation::WhereClause#empty?` | `(...)` forwarding (`delegate`) | ruby/ruby#18326, headline8 `65c3938ba0`; Rails side open #46805 (amatsuda) |
| `InheritableOptions` default proc, `WhereClause#-`/`#merge` | protected send with explicit receiver | headline8 `1ddd4e91a8`; Rails side OO1 (held, wins in every mode) |
| model class ivars (`schema_attributes`, `columns_hash`), `Association#klass` | generic ivar reads on classes | ZJIT team |
| `super` in `PostgreSQL::OID::DateTime#cast_value`, `HWIA#key?` | `GuardSuperMethodEntry` side exit on every call (GSM1) | k0kubun `c16ccfbfaf`, `0410a5eebd` |
| `SqlLiteral.new(s, retryable:)`, `SafeBuffer.new` | `opt_new` has no String branch, so `String.new` builds the keyword Hash (SN1) | **free**; a ZJIT lead, not a Rails one |
| `SQLString#initialize(*)` | empty rest Array the interpreter skips (RA1) | k0kubun `9b6a4d381c` |

**What this means for Rails PRs:** every ZJIT-worse path above is either owned on the VM side or is a Rails shape
that would be made only for ZJIT. DECISIONS asks such a change to win on 4.0.10 on its own; OO1 does (−12.5%
interpreted, −4.5% YJIT per read), lead A has not been measured on 4.0.10 yet. TE1 is the opposite case: its saving is
a YJIT dynamic send that ZJIT doesn't have, so it is YJIT-only and dropped. ZJIT allocates a median 5–7 objects per
request more than the interpreter (Arrays and Hashes; SN1 and RA1 explain part, a +37 Array excess on one casa page
does not yet). The refinement divergence of Shopify/ruby#1101 no longer reproduces on `0d399335b7`.

## Held queue items against the new numbers

Shares are `c14m` interpreter cluster means (and reach of 71); each verdict is prepended to the item's `note`.

| Item | Path on main | Verdict |
| --- | --- | --- |
| TO1 | tag attribute building 2.30% / 41, max 10.8% | **Another look**: still the largest Rails-owned request cluster, ZJIT hold gone. A new shape must keep main's UTF-8 result (Thomas's 11-28 reason) and be measured with and without open #57999, which edits the same methods. |
| OO1 | InheritableOptions reads 0.74% / 62, max 2.6% | **Another look**: unchanged since census 12; ZJIT falls back on the protected `@parent._get(k)` in all 7 apps. Wins in every mode per read (−12.5% / −4.5% / −35%), so it doesn't rest on ZJIT. Whether headline8 already fixes protected sends (Shopify/ruby#1109) was not checked. Needs a request-level wall cohort with A/A first. **Dropped 2026-11-30** after that cohort: no request moved outside A/A in any mode, and headline8 already compiles the protected send ([record](../../bench/upstream/oo1/README.md)). |
| DT1 | dirty tracking 0.38% / 34, max 2.9% | **Another look, conditional**: only with a shape that costs nothing when every attribute is built (CASA's +0.1–0.2% blocks the current head). |
| TWZ1 | TimeWithZone/TZInfo 0.81% / 47, max 15.8% (hackatime job) | **Stays held**: acts only on DST-crossing dates; after the 8.2 beta (Thomas). |
| CIR1 | not a request path | **Stays held**: correctness fix with no affected caller; compatibility freeze. |
| TE1 | ERB escape 0.36% / 37 | **Drop**: its saving is a YJIT dynamic send, ZJIT within A/A, so YJIT-only; the escaping-prepend boundary stands. |
| FH2 | form builder Tags 0.13% / 7 | **Drop**: 1–2 objects per field. |
| LBL1 | `Tags::Translator` I18n 3.6% of blog `GET article edit`, < 0.03% mean | **Drop**: no gain with i18n fallbacks on; the I18n lead is validation messages (B). |
| MK1 | `key_len` 0.06% / 21 | **Drop**: a small part of encryptor setup. See [MEC1](../../bench/upstream/mec1/README.md) for the caller breakdown. |
| PT1 | test-only | **Drop**: no request reach, no accepted suite benefit. |
| CB1, PI3 | `Object#try` 0.002% / 0 | **Drop**: no reach; both had exactness findings. |
| PM1b | — | **Drop**: architectural prototype that adds work. |
| DV1 | debug pages 0 in 71 workloads | **Drop** as performance. |

Item states stay `held` (the queue has no `dropped` state); the verdict at the head of each note says DROP.
