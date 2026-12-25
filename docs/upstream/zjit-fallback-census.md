# ZJIT fallbacks by Ruby instruction, 2026-12-25

**Investigate variable-symbol dispatch in ZJIT first.** Arel's visitor falls back 238 times per request on Ruby 4.1.0 across 13 configurations. Association-cache reads rank first at 376, but removing Sure drops them to 135 and puts the visitor first at 208. Master has the same top ten. Both pins already handle the two collector shapes and the known-shape final reader. Leave Rails unchanged.

[Tool and reproduction](../../bench/upstream/zjit_sites/README.md) · [Raw archive](https://github.com/thomasklemm/lowrail-data/blob/0a4abffa874950fbd7afcd7b95eb93ac84767eb2/bench/upstream/zjit_sites/2026-12-25.tar.xz) · [Lead numbers](zjit-iseq-leads.md)

## Association lookups account for the first four sites

**85 of 133 HTTP workloads** passed in all eight runs with matching locks. Each pin's two instrumented runs cover 850 requests, including zeros. Their `send_count` totals are 111,523,508 on release and 111,726,161 on master. Only send fallbacks are shares of compiled sends. Reads and exits use the same denominator for scale. The archive's `release/matched.tsv` and `master/matched.tsv` list all 9,166 and 9,152 reason/site pairs with both twin rates, full paths and apps. These are workload averages, not production traffic weights.

| Release rank and site (line + bytecode offset) | Reason | 4.1 / master per request | Per 100 sends, 4.1 | Configurations | Related work |
|---|---|---:|---:|---|---|
| 1 `association_cache` associations.rb:100+0 | getivar no_side_exits | 376.43 / 376.43 | 0.2869 | C A D S H L O P G U W | 15, [shape profiles](https://github.com/Shopify/ruby/issues/1099) |
| 2 `association` :73+9 `nil?` | polymorphic send | 293.08 / 293.08 | 0.2234 | B C A D S H N L O G U W | 3, [20877](https://github.com/ruby/ruby/pull/20877) |
| 3 `association` :71+3 `association_instance_get` | polymorphic send | 276.48 / 276.47 | 0.2107 | C A D H N L O G U W | 3, 20877 |
| 4 `association_instance_get` :113+1 `association_cache` | polymorphic send | 274.02 / 274.01 | 0.2088 | C A D S N L O R G U | 3, 20877 |
| 5 `Visitor#visit` visitor.rb:37+25 | send_not_optimized_method_type_optimized | 238.08 / 237.97 | 0.1815 | all except O | 5, [19583](https://github.com/ruby/ruby/pull/19583) |
| 6 `IndexedRow.key_at?` indexed_row.rb:24+20 | singleton_class_seen | 224.48 / 224.52 | 0.1711 | C A D H N L O P R U W | 10, [19669](https://github.com/ruby/ruby/pull/19669) |
| 7 `Association#target` association.rb:59+5 | polymorphic send | 206.14 / 206.24 | 0.1571 | C A D S N O G U W | 3, `is_a?` on the target |
| 8 `stale_state` block belongs_to_association.rb:224+5 | polymorphic send | 197.12 / 197.11 | 0.1502 | C A D S H N L O G U | 3, 20877 |
| 9 `table_name` model_schema.rb:312+10 | getivar no_side_exits | 164.10 / 164.02 | 0.1251 | C A D S H N L O G U W | 15, class ivars |
| 10 `attribute_aliases` attribute_methods.rb:64+1 | megamorphic send | 162.96 / 162.73 | 0.1242 | C A D S N L O G U | 3d, 20877 |
| 11 concurrent-ruby 1.3.8 `[]` non_concurrent_map_backend.rb:22+5 | singleton_class_seen | 159.59 / 159.59 | 0.1216 | O G | 19669, highest gem |
| 17 `WhereClause#empty?` where_clause.rb:8+9 | sendforward_not_specialized | 135.82 / 135.76 | 0.1035 | all | 6, [18326](https://github.com/ruby/ruby/pull/18326) |
| 35 `key?` hash_lookup_type_map.rb:67+3 | exit_patchpoint_no_singleton_class | 67.45 / 67.45 | 0.0514 | O G | F1-f, [19658](https://github.com/ruby/ruby/pull/19658), highest exit |

B blog, C Campfire, A CASA, D Discourse, S Docuseal, H Hackatime, N Lago without prepared statements, L Lago, O Loomio, P PingCRM, R React Starter Kit, G RubyGems, U Sure, W Writebook. Exit locations name where execution resumes, not what created the singleton class.

## Five controls put the visitor first outside Sure

These are optimistic **instruction models**, not request speedups. We counted Callgrind Ir on stock ZJIT without stats, fixed heap, GC off, 3,000 warmups, 5,000 minus zero iterations. All six windows per model and pin were JIT-flat. Association A/A differed by 0.11%, the other four by zero. Separate stats runs check the pattern. No thread CPU estimate: these substitutes change workload or semantics and do not constitute a patch to time on an a1.xxlarge. Do not add the rows.

| Pattern and control | Release base → control Ir | Rate used, 4.1 | Modeled Ir/request, 4.1 / master |
|---|---:|---:|---:|
| Association cache hit, twelve owner classes and layouts → one | 22,061 → 4,264 per 12 | 237.73 | 352,573 / 353,048 |
| Visitor, two variable private targets → one direct empty target | 2,951 → 1,120 per 2 | 238.08 | 217,958 / 217,858 |
| Promise test, twelve non-Promise classes → one | 5,699 → 2,068 per 7 fallbacks | 206.14 | 106,925 / 106,977 |
| `empty?(...)` → no forwarding, empty arguments | 1,395 → 985 | 135.82 | 55,687 / 55,662 |
| `UNSET.equal?` with singleton creation during warmup → before warmup | 1,190 → 986 | 224.48 | 45,793 / 45,802 |

For the first row take the smallest of the first four site counts **within each measured window**, including zeros. This limits double counting but cannot establish that the events occurred on the same hit. The control also improves inlining and removes seven caller-loop fallbacks per twelve calls outside those four sites (master control 4,240). The Promise model credits the entire twelve-call change to seven generic calls.

Both base loops change class on every call (owner for the chain, target for the Promise test), forcing repeated interpreter call-cache misses. Requests that process many records of one class can cost less. Sure contributes 92% of the chain proxy and 89% of the Promise fallbacks. The chain's apparent lead over the visitor depends on these assumptions. The sentinel control reproduces the reason, not the app's history. See `projections.txt`, `without-sure.tsv` and `by-app.tsv`; run `ruby ARCHIVE/results.rb ARCHIVE` from Lowrail to check raw Ir and recompute the projections.

**Decision:** test whether a guarded variable-symbol fast path is worth pursuing alongside the open literal-symbol work in 19583 ([1039](https://github.com/Shopify/ruby/issues/1039), row 11). The [Arel replay](../../bench/upstream/arel_dispatch/README.md) found 23 and 22 targets on two pages. Test those sequences: the model collapses two empty targets to one direct call, while a real visitor must select and enter a handler.

For associations, check which receivers share a method entry before crediting the open 20877; it cannot by itself remove the ivar read. The open 18326 targets ISEQ callees, whereas the forwarded array predicate is native. The singleton PRs 19658 and 19669 closed unmerged. These are related leads, not claims of coverage or new ownership. `search.tsv` and `ownership.tsv` record open and closed Ruby PR and Shopify issue checks. None of these controls justifies a Rails change without independent interpreter evidence.

## Ruby 4.1.0 ships the shape fix for leads 11 and 15a

The live `v4.1.0` tag and the release tarball's revision agree on `149c31e378308005379fb8ccaf649426ebb7a5e1`. GitHub's full-history comparisons put [18616](https://github.com/ruby/ruby/pull/18616) (`b1f89d1b6fb5c09511d4dc7668c86d03b4ac2142`) 98 commits behind that tag and 102 behind master `e85411b17165d17c7b902f09628e590fab61386c`, with the merge itself as common ancestor. See `tag`, `tarball.sha256`, `ancestry.jsonl` and the [release build](ruby-4.1-switch.md).

* Lead 11: on each pin both one-layout and mixed-layout controls made 1,000 real `Composite#<<` appends. All four sinks received their expected totals. **Left 0, right 0** generic reads. The mixed HIR shows two field loads per reader on alternative branches, with a generic branch still available. The old direct-ivar model now changes 1,239 to 1,225 Ir per two appends. There is no reader fallback to credit for that difference.
* Lead 15a: at `--zjit-call-threshold=2 --zjit-max-versions=2` the unchanged [Point example](zjit-iseq-leads.md#lead-15a-our-candidate-build-and-its-numbers-2026-11-03) counts **1,002 compiled `shifted` calls, 0 generic reads**, versus the historical 1,002 reads and draft 0. That whole run includes constant invalidation. Resetting after the setup isolates 1,000 compiled loop calls, 0 generic reads, 0 dynamic sends and 0 exits. A subsequent call on an unseen layout returns 22 instead of 21, with **one** `rb_vm_getinstancevariable`, no dynamic send or exit. The final HIR branches between a field load and `GetIvar`; [codegen](https://github.com/ruby/ruby/blob/149c31e378308005379fb8ccaf649426ebb7a5e1/zjit/src/codegen.rs#L1311-L1322) gives the latter an inline cache. This is a helper execution, not evidence of a cache miss. Both binaries' twins agree on each pin. The separate historical `l15a_probe.rb` output between the example and `loop` in each text file includes its own other-layout test.

## What the comparison covers

Rails `24b33779f469e9271d594c8460f24876a6f910c1`, 200 warmups per workload. Each Ruby has a stock stats pair and a separate site-instrumented pair. Each process must pass two consecutive five-operation conditioning windows and the following five-operation measurement without compilation, failed ISEQs or invalidation. Side exits can execute, but newly compiled exits fail the gate. `gates.tsv` preserves individual outcomes. `flat.tsv` uses only one pin's instrumented twins, `screen.tsv` includes rejects. Neither determines the cross-pin ranking.

Both pins recorded **zero generic reads at Composite left and right** in the instrumented app windows, including excluded windows. Count actual helper calls: on release 2,657,521 reads include just 2,162,287 named fallbacks in the matched site runs. The remainder includes `index_for_name` at attribute_set.rb:562+1 (129.20 / 139.82 per request in the twins). Flat compilation does not guarantee identical profiles. Release stock twins saw 1,226,871 / 1,332,818 generic reads, including 422,121 / 522,901 in Sure. Do not interpret small pin differences as regressions or instrumented rates as exact stock counts.

Of 21 apps attempted, 14 ran in 15 configurations because Lago ran twice. Thinkroom's lock gained a `commonmarker` dependency edge to `rb_sys` on master, excluding nine workloads and leaving the 14 configurations in the legend. Another 39 matching-lock workloads failed at least one gate. Site twins alone admitted 105 on release and 103 on master. We rebuilt vendored Prism and Tokenizers per ABI for Loomio and Discourse. Discourse has no Active Job; its Sidekiq test adapter stayed enabled. Docuseal used pypdfium2 5.16.0 with nine missing symbols set to abort (`pdfium.c`); no PDF behavior is covered.

Seven setups failed: CodeTriage (bluecloth), Chatwoot (vendored commonmarker) and Flow (msgpack) use removed C APIs. Mastodon's flatware-rspec constraints exclude this Ruby. Redprints CFP redirected its edit request (302 instead of 200), Lobsters lacked `prefers_color_scheme` and Fizzy overflowed the stack resolving the primary key. No separate Mastodon without prepared statements or Fizzy MySQL run.

The archive keeps window JSON, build and lock hashes, probes, optimized HIR, ownership searches and Callgrind inputs, counts and gates. Paths use `LOWRAIL`, `SCRATCH`, `MISE` and `SYS` in place of local prefixes. The bench tree IDs identify the enclosing Lowrail checkout, not Ruby. Use the archived model sources and the Ruby descriptions in `results.json`.

## Historical master dry run, 2026-12-21

The most frequent sites were Arel's two collector readers. The less frequent visitor `send` had the larger modeled cost. This older pin predates the shape fix. Its request mix and Rails revision differ from the release run.

### Two reads per append, one dynamic send per visit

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

### Visitor dispatch is worth investigating in ZJIT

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

### Six request pairs did not settle

`warm/` and `warm2/`: 200 warmups per workload, then the [flat gate](../../bench/upstream/zjit_sites/README.md). Of 26 HTTP pairs, 20 passed both sides (200 requests, 11,283,741 compiled sends). Rejected: blog article redirect, Campfire bot messages GET, CASA case, case edit, volunteers and case contacts. Three non-HTTP workloads stay in the raw files. `warm.log` gives the decisions; `warm-screen.tsv` includes rejected requests for diagnosis only. The exclusions matter: the two collector sites each reach 336.46 per request in that screen. All primary reason totals reconcile, including non-Rails locations. Of 10,923 exits in accepted requests, 10 have no Ruby site (stub counters). No out-of-memory compilation errors.

`sites/`, `sites2/`, `flat.tsv` and `screen.tsv` keep the separate 50-warmup tooling pilot on the same copies. `price/` and `thread_reader/` hold the instruction runs; `*-stats.jsonl` hold the mechanism checks. `initial-probe.jsonl` is an incomplete, discarded development probe: its measuring loop compiled and the first attempted one-shape control still had both reader fallbacks. It supplies no prices.
