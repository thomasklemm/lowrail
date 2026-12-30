# Reproduce census 16

[Results and caveats](../../../docs/upstream/rails-main-census-2026-12-29.md). Use disposable app copies and local
databases only. Needs PostgreSQL 17 (peer auth), Redis, memcached, corepack for Mastodon's yarn, the sampling
Valgrind (`script/cpu-census build`) and `script/bench-valgrind` for the per-call prices.

```sh
c=bench/upstream/census16
main=71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9
old=e83516d0b1378f4c3dab39bc9ef173344f2a3186
script/census setup --rails "$main" --ruby 4.1.0 --apps blog,campfire,rubygems,casa,pingcrm,hackatime,redprints-cfp,react-starter-kit,fizzy
script/census setup --rails "$main" --ruby 4.1.0 --apps writebook,mastodon,lobsters --ruby-overlays fixtures/corpus/frontier-master
script/census setup --rails "$main" --ruby 4.0.10 --apps codetriage
```

`run.sh OUT RUBY APP PHASE...` measures one app: main, old, main, old, so drift shows up in the A/A. It clears the
environment, sources `heap.sh` and keeps arms that already have a result. `queue.rb` runs it for many apps and never
runs one app copy twice at once. `merge.sh` links finished arms into the layout `census15/compare.rb` reads.

```sh
for phase in interp alloc-interp alloc-yjit alloc-zjit yjit zjit stats-zjit; do bash "$c/run.sh" "$out/apps" 4.1.0 blog "$phase"; done
bash "$c/merge.sh" "$out/apps" "$out/merged"
ruby bench/upstream/census15/compare.rb "$out/merged" interpreter cold cold2 cm cm2
ruby bench/upstream/census15/compare.rb "$out/merged" interpreter aold aold2 am am2
```

CodeTriage runs on 4.0.10 without the ZJIT phases. Compare it alone.

**Memory.** A JIT arm under Callgrind reaches 2.5 GB. Six at once ran a 16 GB machine out of memory. Use three workers
or fewer per 16 GB.

## Which merge

`steps.sh` measures a few operations at points across the range, once forward and once back, to find where an increase
starts. `pairs.sh` prices a merge against its first parent on whole requests, two runs a side. `joins.rb` and `merges.rb` hold
the per-call cases for `script/upstream-bench`, with the first parent as `--base` and the merge as `--candidate`.
`scan.rb` counts objects per call on one checkout, for walking a range. `ranges.rb` compares the two ends per call.
Give Bundler a full clone of Rails: a partial clone stalls on its lock.

```sh
bash "$c/pairs.sh" "$out/walk" 4.1.0 lobsters census "GET story.json,GET tag" "$rails" 61076:85e85b66e6
script/upstream-bench --out "$out/pair" --base "$parent" --candidate "$merge" --gems activesupport,activemodel,activerecord \
  --with sqlite3 --ruby 4.1.0 --valgrind "$vg" --modes interp --warmup 100 -n 50 "$c/joins.rb"
```

```sh
bash "$c/steps.sh" "$out/steps" 4.1.0 casa census "GET supervisors" "$rails" $(git -C "$rails" log --first-parent --reverse --format=%h "$old..$main" | awk 'NR % 13 == 0')
```

## The branches

`table-names.patch` (TIS1) and `load-join-dependency.patch` (EJD1, withdrawn) each apply to `$main`. `eager_loading.rb` holds the
per-call cases of both; under YJIT use `--warmup 400`, as some windows still compiled after 100. The whole requests use
`run.sh` with `OLD=$main MAIN=$checkout@$head`.

`table_names.rb` prices `tables_in_string` by size and shape. For `table_names_large.rb` (1 MB) run only the `ir` worker:
the harness's object count makes thousands of calls without GC and ran a 16 GB machine out of memory.

`eager-loading.patch` is the withdrawn ELM1. `stale_answers.rb` shows why, and `reentrant_load.rb` shows what is
wrong with EJD1.
