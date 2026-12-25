# Guarding Arel visitor names, 2026-12-25

**Park ZJIT lead 5 before a VM prototype.** Three hand-picked names help in a replay with empty methods. Neither CASA page yielded a clean whole-request denominator, so the replay cannot establish a visible request gain. Hash lookup variation obscures the cost of missed guards.

## A previous-name cache would miss most calls

On Ruby master `e85411b17165d17c7b902f09628e590fab61386c` and Rails `24b33779f469e9271d594c8460f24876a6f910c1`, [sequences.rb](sequences.rb) traced the main thread at `Visitor#visit` line 37. It recorded the node class and actual dispatch symbol in order for five requests after ten warmups, twice in separate processes. Of the [85 matched workloads](../../../docs/upstream/zjit-fallback-census.md) across 14 configurations, 84 reproduced the entire sequence. Discourse topic varied. We added CASA edit for replay only.

In each twin, 73 windows had visits, with 6 to 35 names (median 18); 67 had more than eight. Across 97,462 and 97,415 visits, choosing the best name separately for each window covers 38.8% of visits, and the best three cover 63.7% and 63.8%. Only 18.5% of adjacent pairs within requests repeat a name, or 9.1% excluding both Lago configurations. These are visit-weighted observations, not predictions of what a short profile would choose.

Tracing sees sends even when the census registers no site fallback, as in Loomio. Eight other workloads differ in twin A, including Hackatime dashboard stats (835 visits versus 435 fallbacks per window) and Sure budget (7,210 versus 7,905). Writebook leaf had 230 visits per request against 2,830 census fallbacks. Warming all workloads 200 times first restored 2,830 visits in both extra traces (`expanded/`). [skew.rb](skew.rb) keeps the two measures separate.

## Three names cover just over half the CASA calls

Each page repeated exactly across ten requests. Counts below are per request.

| CASA GET | Visits | Classes | Names | Top one | Top three | Adjacent repeats |
|---|---:|---:|---:|---:|---:|---:|
| Case edit | 1,162 | 25 | 23 | 344 | 665 | 71/1,161 |
| Supervisors | 411 | 23 | 22 | 112 | 222 | 16/410 |

[Replay](guarded.rb) selects Arel attribute, equality and Active Model attribute from twin A and requires twin A2 to match exactly. This tests the same sequences used to select the names. A scratch visitor copies the pinned method, looks up each symbol in the populated dispatch cache and calls an empty private method. Guards compare symbols and call directly on a hit, otherwise retaining `send`. This optimistic model knows the distribution in advance and flattens recursion. Rails and Ruby are unchanged.

| Sequence | One guard, Ir change | A/A | Three guards, Ir change | A/A |
|---|---:|---:|---:|---:|
| Edit | −18.3% | 0.208% | −37.3% | 0.007% |
| Supervisors | −16.6% | 0.031% | −36.1% | 0.042% |
| 400 alternating ValuesList/BindParam misses | −1.8% | 0% | +6.8% | 0% |

Callgrind, fixed heap, GC off, separate stock twins for each comparison. **Neither miss percentage isolates guard cost.** Although each miss A/A is zero, the stock baselines differ by 2.4% between batches. `callgrind_annotate --auto=no --threshold=100` on the miss dumps attributes the entire difference to `find_table_entry_ind` in `st.c`. Per 400 misses, this hash probe accounts for +29,000 of +31,800 instructions with three guards and −11,600 against −8,800 with one. Both leave +2,800 instructions outside the probe. We did not establish why the hash probes varied.

[Stats twins](guard_stats.rb) were compilation-flat with zero exits. Three guards cut optimized-method fallbacks from 1,162 to 497 and 411 to 189 per walk, and dynamic sends fell by 761 and 237 respectively. The instruction delta includes other dispatch effects.

Stock CASA Callgrind A/A used GC on, 200 warmups per page, conditioning until counters settled, then zero and four requests. Edit's second twin compiled one ISEQ and 26 side exits; both supervisors twins compiled three ISEQs and 54 side exits each. Reject both pairs. No timing claim, VM patch, ruby-bench comparison or VM semantic tests. Revisit only with a stable request baseline.

## Literal sends leave this case open

The December 25 open and closed search (`search.tsv`, `owners.tsv`) found tekknolagi's open Ruby PR 19583 at `9be5936936`. Its `rewrite_opt_send` rejects nonconstant names with `SendNameNotConstantSymbol`. It neither covers this case nor reserves profiling, but changes the same rewrite. Open Ruby PR 21164 also targets literal symbols for `public_send`. Coordinate before building on this work.

Closed Shopify tracker 1039 has no assignee on row 11. Earlier experiment `315cb1edd6` profiled names and skipped megamorphic and skewed megamorphic sites. CASA has 22–23 names over a full request, but we cannot infer how that experiment would classify it from five default samples and eight buckets. Treat this as existing work and discuss the design on the tracker before any upstream proposal.

## Recheck the run

Use the `arel_dispatch/guarded-2026-12-25` and `zjit_sites/2026-12-25` archives in [data.tsv](../../../data.tsv). Set `d` and `out` to their respective extracted roots. The first includes the request driver, traces, counters and Callgrind dumps.

```sh
b=bench/upstream/arel_dispatch
ruby "$b/skew.rb" "$d" "$out" | cmp - "$d/skew.tsv"
ruby "$d/verify-l5.rb" "$d"
```

To collect fresh traces, run `ruby "$b/sequences.rb" censusz "$master/bin" "$out" "$app" "$d/$t/$app.json"` from Lowrail for each configuration and `t=a,a2` in a fresh output tree with absolute paths and the original locks and binary. For replay, set `LOWRAIL_RAILS` to the pinned Rails checkout and use empty `base`, `one` and `three` directories beside the twins.

```sh
for n in one three; do
  script/upstream-bench --ruby "$master/bin/ruby" --base "$d/base" --candidate "$d/$n" \
    --gems '' --out "$d/price-$n" --modes zjit --valgrind "$vg" -n 40 --warmup 150 "$b/guarded.rb"
done
for t in a a2; do
  for n in base one three; do
    UPSTREAM_BENCH_TREE="$d/$n" "$master/bin/ruby" --zjit --zjit-stats-quiet \
      --zjit-exec-mem-size=512 --zjit-mem-size=1024 "$b/guard_stats.rb"
  done
done
```
