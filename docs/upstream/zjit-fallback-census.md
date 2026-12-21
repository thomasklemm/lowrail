# ZJIT fallbacks by Ruby instruction, 2026-12-21

**Master dry run, not the release census.** The most frequent sites are Arel's two collector readers. The less frequent visitor `send` has the larger modeled cost. Keep these with [existing leads 11 and 5](zjit-iseq-leads.md); no new upstream work. The full 4.1.0 and master runs still need separate A/A pairs on the same Rails revision.

## Two reads per append, one dynamic send per visit

[Tool and reproduction](../../bench/upstream/zjit_sites/README.md) · [raw archive](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/zjit_sites/master.tar.xz) (`warm.tsv` ranks all 3,627 Rails/gem pairs). Ruby master `9719c12f939489609c5c9254c8dfb56912f34cdd` plus the stats patch, Rails `53dff17f75303299a59be7a974c363e0cd00c530`, blog and Campfire on SQLite, CASA on PostgreSQL. B = blog, F = Campfire, C = CASA. The table shows the first ten, then the highest gem and exit. Numbers after `+` are bytecode offsets. Lead numbers refer to [the queue](zjit-iseq-leads.md).

| Site | Reason (short) | A / A2 per request | Per 100 compiled sends | Apps | Related work |
|---|---|---:|---:|---|---|
| `Composite#<<` left, composite.rb:21+1 | getivar no_profile_missing_ic | 141.25 / 141.25 | 0.2504 | B F C | 11, [ruby/ruby 18616](https://github.com/ruby/ruby/pull/18616) |
| `Composite#<<` right, :22+9 | getivar no_profile_missing_ic | 141.25 / 141.25 | 0.2504 | B F C | 11, same append |
| `IsolatedExecutionState.[]` isolated_execution_state.rb:32+5 | getivar no_profile_missing_ic | 97.35 / 98.83 | 0.1739 | B F | 11 family, thread reader |
| `Visitor#visit` visitor.rb:37+25 | send_not_optimized_method_type_optimized | 83.30 / 83.34 | 0.1477 | B F C | 5, [Shopify/ruby 1039](https://github.com/Shopify/ruby/issues/1039) row 11 |
| `loaded_mapped_table` model_schema.rb:228+0 | getivar no_side_exits | 75.40 / 75.40 | 0.1336 | F C | 15, [census 14 class ivars](zjit-census-14.md#where-zjit-does-worse-on-rails-main) |
| `destination_key_value` preloader/association.rb:289+5 | getivar no_profile_missing_ic | 73.60 / 73.60 | 0.1305 | B C | 11 family |
| `schema_attributes` model_schema.rb:237+10 | getivar no_profile_missing_ic | 72 / 72.16 | 0.1278 | B F C | 11 family |
| `WhereClause#empty?` where_clause.rb:8+1 | getivar no_profile_missing_ic | 69.65 / 69.65 | 0.1235 | B F C | 6, 11 |
| same method :8+9 | sendforward_not_specialized | 69.65 / 69.65 | 0.1235 | B F C | 6, 1039 rows 20/22 |
| `attribute_aliases` attribute_methods.rb:64+1 | send_megamorphic | 67.25 / 67.25 | 0.1192 | F C | 3d, [Shopify/ruby 1099](https://github.com/Shopify/ruby/issues/1099) |
| URI 1.1.2 `merge` generic.rb:1137+7 | send_not_optimized_method_type_optimized | 27 / 27 | 0.0479 | F | 5 family, literal `__send__` |
| i18n 1.15.2 `translate` backend/base.rb:28+0 | exit_exception_handler | 6.1 / 6.1 | 0.0108 | B C | 17, likely non-local return into `translate` |

`translate` has no rescue or ensure. [Ruby's VM](https://github.com/ruby/ruby/blob/9719c12f939489609c5c9254c8dfb56912f34cdd/vm.c#L3390-L3428) also resumes callers after a non-local return. The `return nil` inside `Simple#lookup`'s `keys.inject` block (`backend/simple.rb:98,101`) could explain these exits. Offset zero identifies the resumed method, not the return site. We did not trace that path.

`send_count` = dynamic + optimized sends in ZJIT's accounting, including inline sends. Only send fallback rows are shares of those calls. Reads and exits use the same denominator for scale. These are rates over **all** accepted requests, including zeros, not a traffic mix or shares of CPU. A counter identifies a path, not the receiver history. In particular, `no_profile_missing_ic` does not establish that a site sees multiple shapes.

## Visitor dispatch is worth investigating in ZJIT

Fixed-heap Callgrind Ir, GC disabled, `script/upstream-bench` on the same binary without stats, 3,000 warmups and 5,000 minus zero iterations. Both base runs agree and all JIT windows passed. Separate stats twins verify the target events disappear in each control. These are optimistic **models**, not measured request savings or time. No wall or thread CPU claim on this four-CPU orb.

| Model | Base → control Ir per iteration | Pricing assumption | Modeled Ir/request |
|---|---:|---|---:|
| Variable `send` to two empty private targets → one direct target | 2,953 → 1,201 | 876 per visit × 83.32 | 72,988 |
| Two real Composite appends to empty sinks → direct ivars | 1,668 → 1,254 | 207 per **pair of reads** × 141.25 | 29,239 |
| Class ivar getter on 12 model classes → constant | 7,037 → 5,523 | 1,514 divided by 8 fallback reads × 75.4 | 14,269 |
| Thread state lookup after five layout changes → same final layout before warmup | 1,183 → 1,095 | 88 per read × 98.09 | 8,632 |

The visitor estimate includes the control's cheaper direct call to an empty target. Real visitors still have to select and run a handler. Neither side measures dispatch-table lookup; see [the independent replay](../../bench/upstream/arel_dispatch/README.md). The collector control bypasses private readers, not a proposed patch. The separate Rails shape change [ACP1](../../bench/upstream/acp1/README.md) has interpreter evidence but stays parked. The class model credits all twelve simplified getters to eight fallback hits, including any inlining benefit; seven polymorphic caller fallbacks remain on both sides. The thread model reproduces the reason, not proof of how the app acquired it. These last two are ZJIT questions, not reasons to freeze Rails state. Do not add the projections.

The ranking depends on the app mix. CASA lost four of its ten HTTP workloads but still supplied 74% of accepted collector reader fallbacks and 69% of visitor `send` fallbacks, with none at the thread reader. A broader census could change their order.

Checked open and closed ruby/ruby PRs and Shopify/ruby issues on December 21. [18616](https://github.com/ruby/ruby/pull/18616) is open on shape profiles; the related [20359](https://github.com/ruby/ruby/pull/20359) merged, so the old counter name alone cannot price a read. [20877](https://github.com/ruby/ruby/pull/20877) covers polymorphic method entries, not proof of coverage for megamorphic sites. The closed 1039 tracker is historical context, not a claim that a fix shipped. No new ownership claim.

## Six request pairs did not settle

`warm/` and `warm2/`: 200 warmups per workload, then the [flat gate](../../bench/upstream/zjit_sites/README.md). Of 26 HTTP pairs, 20 passed both sides (200 requests, 11,283,741 compiled sends). Rejected: blog article redirect, Campfire bot messages GET, CASA case, case edit, volunteers and case contacts. Three non-HTTP workloads stay in the raw files. `warm.log` gives the decisions; `warm-screen.tsv` includes rejected requests for diagnosis only. The exclusions matter: the two collector sites each reach 336.46 per request in that screen. All primary reason totals reconcile, including non-Rails locations. Of 10,923 exits in accepted requests, 10 have no Ruby site (stub counters). No out-of-memory compilation errors.

`sites/`, `sites2/`, `flat.tsv` and `screen.tsv` keep the separate 50-warmup tooling pilot on the same copies. `price/` and `thread_reader/` hold the instruction runs; `*-stats.jsonl` hold the mechanism checks. `initial-probe.jsonl` is an incomplete, discarded development probe: its measuring loop compiled and the first attempted one-shape control still had both reader fallbacks. It supplies no prices.
