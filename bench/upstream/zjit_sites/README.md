# ZJIT fallback census

[Release census and prices](../../../docs/upstream/zjit-fallback-census.md). This is a diagnostic build for disposable census copies only. Do not install it over a stock Ruby or use stats-enabled code to price a change.

## Compare 4.1.0 and master

Use [sites-41.patch](sites-41.patch) instead of the dry-run patch below on `149c31e378` and `e85411b171`. Build a stock and a patched Ruby per pin with the same options. On Linux with static Ruby, after installing stock you can apply the patch, `make ruby` and copy just `ruby` and the `bundle` launcher (adjust its shebang) to a separate bin directory. They share the stock gems. Check `RUBY_REVISION`, `RubyVM::ZJIT.enabled?`, the executable hashes and `probe.rb`. Keep the release tarball's `revision.h` outside any enclosing Git checkout or verify it after building.

The merged shape dispatch can call `rb_vm_getinstancevariable` without incrementing a fallback reason. This patch also counts executions of `gen_getivar`'s emitted helper call. `rank.rb` checks against `ccall_rb_vm_getinstancevariable`, then subtracts named read reasons **at that same site**. Only the remainder becomes `getivar_without_reason`. A helper can use its own inline cache. These are generic reads, not necessarily cache misses.

Use the same prepared copies on Rails `24b33779f469e9271d594c8460f24876a6f910c1`, `fixtures/corpus/frontier-master` and the same resolved lock per app. For each pin set `dir` to `$s/data/release` or `$s/data/master`, `stock` and `rb` to the stock and patched executables, and `apps` to the comma-separated configuration names. Run each pair separately with the flags below:

```sh
flags='--zjit-exec-mem-size=512 --zjit-mem-size=1024'
for mode in stock sites; do
  exe=$stock; export CENSUS_ZJIT_SITES=stock
  if [ "$mode" = sites ]; then exe=$rb; export CENSUS_ZJIT_SITES=1; fi
  CENSUS_WARMUP=200 script/census run --ruby "$exe" --apps "$apps" --modes zjit \
    --stats="$flags" --aa --label "$mode" --out "$dir"
done
ruby "$here/rank.rb" "$dir/sites" "$dir/sites2" > "$dir/flat.tsv"
# Once both pins are complete:
ruby "$here/matched.rb" "$s/data/release" "$s/data/master" > "$s/data/gates.tsv"
```

`matched.tsv` in each directory uses only workloads with identical locks that passed in all eight runs (two pins × stock and instrumented × twins). Keep failed setups and incomplete pairs separate. For leads 11 and 15a run `readers.rb single` and `mixed` at default thresholds, `loop` and `other` with `--zjit-call-threshold=2 --zjit-max-versions=2`, twice on each binary with `--zjit --zjit-stats-quiet` and the memory flags. Use `--zjit-dump-hir` separately to see the shape branches. `example.rb` in the archive is the unchanged documentation example; `ruby ... -e 'load ARGV.first; p RubyVM::ZJIT.stats' example.rb` reads the whole run.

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
export LOWRAIL_RAILS=$(echo "$s"/master/lib/ruby/gems/*/bundler/gems/rails-24b33779f469)
mkdir -p "$s/base" "$s/ideal"
script/bench-valgrind "$s/vg"
for model in price thread_reader sends dispatch association guards; do
  for side in base ideal base; do
    UPSTREAM_BENCH_TREE=$s/$side "$rb" --zjit --zjit-stats-quiet $flags "$here/price_stats.rb" "$model"
  done > "$s/data/$model-stats.jsonl"
  script/upstream-bench --ruby "$stock" --base "$s/base" --candidate "$s/ideal" --gems '' \
    --out "$s/data/$model" --modes zjit --valgrind "$s/vg" -n 5000 "$here/$model.rb"
done
```
