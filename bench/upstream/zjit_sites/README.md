# ZJIT fallback census

[Master dry run and prices](../../../docs/upstream/zjit-fallback-census.md). This is a diagnostic build for disposable census copies only. Do not install it over a stock Ruby or use stats-enabled code to price a change.

## What a site means

[sites.patch](sites.patch) adapts the [per-ISEQ approach](../../../docs/upstream/zjit-iseq-leads.md) to master `9719c12f939489609c5c9254c8dfb56912f34cdd`. It adds an increment next to the primary send fallback, get/set ivar fallback and side-exit reason increments when stats are enabled. No stack sampling. Boxed cells share ZJIT's ISEQ call storage and reset with `reset_stats!`. Only nonzero cells reach Ruby. The key is `site:reason:label@path:line+offset`, using the instruction's frame state (including inlined frames), with the offset in YARV words from the start of that ISEQ. For example two sends on the same line can have different offsets. Generated code with identical keys coalesces. Don't assume offsets survive a Ruby or source change.

Ordinary side exits identify the interpreter resume point, not necessarily the cause of invalidation. Exception-handler exits name the ISEQ the VM resumes after unwinding (a rescue/ensure ISEQ, or a method receiving a break or non-local return) at offset zero, not the resume point. Compile-error and unprofiled function stubs have no emitting Ruby instruction; keep their totals without inventing a site. This measures events ZJIT counts, not every slow C helper or interpreter call. Secondary breakdowns (e.g. the type of an optimized method) are not additional fallbacks.

## Run on a clean checkout of the Ruby pin

From Lowrail with the census prerequisites, a base Ruby, Rust, bison and autoconf on PATH, `src` an absolute Ruby source directory and `s` an absolute scratch directory:

```sh
here=$PWD/bench/upstream/zjit_sites
git -C "$src" apply --check "$here/sites.patch"
git -C "$src" apply "$here/sites.patch"
(cd "$src" && ./autogen.sh && ./configure --prefix="$s/master" --enable-zjit --enable-yjit --disable-install-doc && make -j4 && make install)
rb=$s/master/bin/ruby
flags='--zjit-exec-mem-size=512 --zjit-mem-size=1024'
"$rb" --zjit --zjit-stats-quiet $flags "$here/probe.rb"
apps=casa,campfire,blog
script/census setup --ruby "$rb" --rails 53dff17f75303299a59be7a974c363e0cd00c530 \
  --ruby-overlays fixtures/corpus/frontier-master --apps "$apps"
CENSUS_WARMUP=200 CENSUS_ZJIT_SITES=1 script/census run --ruby "$rb" --apps "$apps" \
  --modes zjit --stats="$flags" --aa --label warm --out "$s/data" --jobs 3
ruby "$here/rank.rb" "$s/data/warm" "$s/data/warm2" > "$s/data/warm.tsv" 2> "$s/data/warm.log"
```

Use `--only 'GET articles'` for a single workload. The probe checks two sends on one line, another on the next, two unequal windows and a fixnum overflow in a nested call. Recheck the instrumented paths and probe when porting to a different Ruby revision.

After warming all workloads, each gets up to 20 conditioning windows of five operations until two consecutive windows have no compilations, compiled side exits, failed ISEQs or invalidations. Measure once for five more operations. Keep every gate and every measured window, including failures. A nonzero OOM counter at boot or in any window aborts. Rank HTTP workloads only, requiring both twins to pass conditioning and measurement. `--screen` separately includes non-flat requests for diagnosis. The ranker checks site sums against reasons and reasons against totals even on excluded workloads. Keep the paired JSON files; the TSV alone cannot reconstruct the gates.

## Price a pattern

Use the Rails checkout installed by Bundler. `base` and `ideal` are empty marker directories under the Lowrail checkout; the same script selects the control by directory name. The Git SHA in the bench metadata belongs to Lowrail. The stats probe checks the mechanism separately from instruction counting.

```sh
export RAILS_TREE=$(echo "$s"/master/lib/ruby/gems/*/bundler/gems/rails-53dff17f7530)
mkdir -p "$s/base" "$s/ideal"
script/bench-valgrind "$s/vg"
for model in price thread_reader; do
  for side in base ideal base; do
    UPSTREAM_BENCH_TREE=$s/$side "$rb" --zjit --zjit-stats-quiet $flags "$here/price_stats.rb" "$model"
  done > "$s/data/$model-stats.jsonl"
  script/upstream-bench --ruby "$rb" --base "$s/base" --candidate "$s/ideal" --gems '' \
    --out "$s/data/$model" --modes zjit --valgrind "$s/vg" -n 5000 "$here/$model.rb"
done
```
