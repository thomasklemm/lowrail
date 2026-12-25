# Arel visitor dispatch, 2026-12-21

[December 25 follow-up: guarded dispatch on real target sequences](guarded.md).

**Park the Rails change. Keep the variable-name `send` case with existing ZJIT lead 5.** On the two HTTP workloads with the largest sampled dispatch shares in census 14, removing dispatch and the empty target call in replay models 1.17% and 1.02% of whole-request interpreter instructions. Replay shows no object difference. No branch, patch, upstream action or request speed claim.

## What runs after warmup

I summed the retained `visitor.rb:35` and `:37` self instructions per workload in [census 14](../../../docs/upstream/data/rails-main-census-14/labels/c14m-interpreter.json.gz), then divided by that workload's total. The first two are jobs (Hackatime and CodeTriage). The next two are authenticated CASA HTML GETs: the case edit form and supervisors list. Both render views against local PostgreSQL. The census's 33/36 for `send` means 33 above A/A among 36 with retained samples, out of 71 total. An absent sample is not a count of zero calls.

[Counts](count.rb) on Rails main `7fefa9d0c6309b4a113c9f9d22a2737f132dda48`, Ruby 4.0.10 `a704b7cd95`. Ten warmups then two traced operations, same counts. SQL excludes schema notifications and includes query-cache hits. These columns count separate events, not a partition of SQL.

| Workload | SQL (cached) | StatementCache executions | ToSql compilations | Visits |
|---|---:|---:|---:|---:|
| CASA GET casa case edit | 77 (15) | 26 | 51 | 1,162 |
| CASA GET supervisors | 25 (1) | 1 | 24 | 411 |
| CASA GET casa case | 54 (9) | 13 | 41 | 581 |
| CodeTriage perform SendSingleTriageEmailJob | 8 (0) | 0 | 6 | 121 |
| CodeTriage GET home | 1 (0) | 0 | 1 | 17 |
| SQLite blog GET articles | 3 (0) | 0 | 3 | 18 |
| SQLite blog GET article | 2 (0) | 2 | 0 | 0 |

[StatementCache](https://github.com/rails/rails/blob/7fefa9d0c6309b4a113c9f9d22a2737f132dda48/activerecord/lib/active_record/statement_cache.rb#L163-L187) compiles when built, then substitutes binds and runs SQL. No `cacheable_query` calls on these warm operations. The single article already skips Arel. Ordinary [AST queries](https://github.com/rails/rails/blob/7fefa9d0c6309b4a113c9f9d22a2737f132dda48/activerecord/lib/active_record/connection_adapters/abstract/database_statements.rb#L23-L75) still compile, even with prepared statements. A result-cache hit can come after compilation.

Each [visit](https://github.com/rails/rails/blob/7fefa9d0c6309b4a113c9f9d22a2737f132dda48/activerecord/lib/arel/visitors/visitor.rb#L17-L49) reads the visitor's identity hash, indexes by `object.class`, tests the collector and sends the cached symbol to itself. The collector was always Composite on the two pages. Name construction and ancestor fallback are cold work. The edit trace has 25 node classes and 23 targets, supervisors 23 and 22. Attributes alone account for 344 and 112 visits.

## Price of making dispatch free

[Replay](replay.rb) takes each page's exact warm class-to-symbol sequence, with one stand-in object per class. It runs the Rails method with private, empty two-argument targets returning the collector. The impossible control returns the collector straight from `visit`. Both retain the walk and outer call. This charges the lookup, branch, dynamic send **and** entering an empty target. Even an ideal static call would still enter a target. This is an optimistic model, not a mathematical bound: real handlers recurse, have different code and cache state, and no SQL is generated in replay.

| Ruby 4.0.10 | Edit Ir (base spread) | Supervisors Ir (base spread) | Approx. Ir/visit |
|---|---:|---:|---:|
| Interpreter | 1,610,494 (2,848) | 570,789 (2,176) | 1,386–1,389 |
| YJIT | 680,087 (448) | 240,289 (704) | 585 |
| ZJIT | 1,563,681 (1,504) | 553,635 (432) | 1,346–1,347 |

`script/upstream-bench`, same binary all three modes, fixed heap, GC off, 150 warmups, 100 minus zero calls, mean of base twins minus empty. All JIT windows flat. Zero object **difference** in all six cells (including the same −0.001 first-window offset on both sides for edit).

Cross-check: [CPU census](../../../script/cpu-census), four whole requests after 50 warmups plus JIT conditioning. The actual interpreter lines together sample at 1,363,660 of 137,559,470 Ir (0.99%) and 501,905 of 56,227,749 (0.89%). Whole-page A/A spreads 0.015% and 0.042%. The replay estimates above are deliberately larger. Both JITs compiled in measured app windows, so reject their whole-page Ir denominators. The per-request JIT projections come only from replay, not from dividing by interpreter totals.

## Whole-request elapsed time

On this a1.xxlarge (Intel(R) Xeon(R) Processor @ 2.60GHz, model 106), [timing.sh](timing.sh) pins the client to CPU 2. [wall.rb](wall.rb) times the unmodified Rack requests including database waits and response checks with CLOCK_MONOTONIC. Two fresh processes per mode in reverse order on the second pass. Alternate the pages, 70 warm and 30 measured windows per page, three calls per window with GC off. These are baseline medians in ms/request, with the range of window averages in parentheses. No candidate could skip dispatch without also losing the SQL, so there is no whole-page A/B.

| Mode | Case edit A / A | Supervisors A / A | Windows with JIT activity, edit; supervisors |
|---|---|---|---|
| Interpreter | 64.13 (61.95–74.26) / 64.30 (62.15–67.92) | 28.13 (26.76–31.86) / 27.16 (26.40–29.58) | n/a |
| ZJIT, rejected | 53.90 (51.05–58.25) / 57.39 (54.32–65.84) | 22.94 (21.70–26.97) / 24.84 (23.31–29.46) | 0/1; 1/1 |
| YJIT, rejected | 35.45 (32.98–41.24) / 36.96 (35.36–41.12) | 16.15 (15.23–21.98) / 17.26 (15.86–18.85) | 30/30; 15/15 |

Reject the entire JIT pair if any timed window moved counters. No trimming, retries or conversion from instructions to time.

The separate replay `--wall` statistic is **thread CPU time**, excluding PostgreSQL and rendering. Difference of reported base and empty estimates per page sequence, 30 fresh-process rounds, ten windows per process, GC off. All JIT windows flat, all A/A 95% intervals contain zero and all change intervals exclude it. See each `table.md` and `results.json` in the archive for the paired ratios, intervals and individual windows.

| Replay | Edit µs | Supervisors µs | A/A 95% intervals, edit; supervisors |
|---|---:|---:|---|
| 4.0.10 interpreter | 154.68 | 54.37 | −0.7…+1.5%; −0.4…+1.4% |
| 4.0.10 YJIT | 61.81 | 21.85 | −0.2…+0.2%; −0.7…+0.3% |
| 4.0.10 ZJIT | 143.41 | 51.18 | −0.8…+0.5%; −0.7…+1.0% |
| Separate master ZJIT | 132.34 | 47.36 | −0.4…+0.4%; −0.5…+0.5% |

For scale, even the interpreter replay differences are smaller than the 0.17 and 0.97 ms gaps between the two unmodified request medians. This comparison is illustrative, not a noise threshold or an observed latency saving.

## Why stop here

* Directly dispatching common node types could remove real interpreter work, but even the most frequent class covers under 30% of either trace. Every other type pays the extra test, worst on a tree with no attributes. A class switch must preserve subclass-specific methods, adapter overrides, ancestor fallback, missing handlers and errors inside handlers. Duplicating the visitor table for this fraction fails the readability gate. No measured interpreter or allocation win for that sketch.
* Inlining `dispatch` or organizing call sites for a JIT keeps the hash and send. The cache already stores symbols. This is helper inlining or a JIT workaround, with no objects to remove. Instead, keep these sequences as a test input for profiled variable-name sends. No behavior change to differential-test.

On separate master `ad610c487e09a23d294662680a58f9a02a67fe50`, [stats.rb](stats.rb) gives 1,162 and 411 `send_fallback_send_not_optimized_method_type_optimized` per replay vs zero empty, plus 569 and 203 polymorphic fallbacks. Both twins agree. `steady.jsonl` records zero compiled and failed ISEQs, invalidation time and OOM errors. It did not record side-exit compilations or invalidation counts; the separate master wall cohort checked both. `stats.jsonl` was a diagnostic with a newly compiled measurement block, excluded.

This is [existing lead 5](../../../docs/upstream/zjit-iseq-leads.md), not a new Ruby proposal. [ruby/ruby#19583](https://github.com/ruby/ruby/pull/19583) explicitly requires a constant symbol. [#20877](https://github.com/ruby/ruby/pull/20877) handles classes sharing a method entry, relevant to `class` but not 23 different targets. [Shopify/ruby#1039](https://github.com/Shopify/ruby/issues/1039) row 11 already tracks profiled names. No claim about that branch or ruby-bench.

An independent Astra subagent checked the method, archive and verdict. Opus 5.5 reviewed the record in the coordinator thread (2026-12-21) and agrees: the replay over-charges on purpose, the CPU-census lines confirm about 1%, no objects move, and a class switch would not pass the readability gate, so park. Reopen for a simple change that cuts work across node types. Measure an all-miss tree too, such as a `ValuesList` of `BindParam` nodes for an Attribute fast path.

## Prior work

Rails merged [#36483](https://github.com/rails/rails/pull/36483) removing the splat array, [#36645](https://github.com/rails/rails/pull/36645) sharing the cache (kamipo preferred the smaller diff over sharing visitors), and [#45934](https://github.com/rails/rails/pull/45934) using symbols and identity lookup. Later `visitor.rb` commits concern Ractor isolation (`9e8fe3955bf2`) and docs. [#59404](https://github.com/rails/rails/pull/59404) changed iteration in ToSql, not node dispatch. Recent `to_sql.rb` commits concern DISTINCT ON, literals, joins and ValuesTable. Open and closed PR searches and file checks in `pr-search.tsv`, `search.txt`, `open.tsv` and `prs.tsv` found no competing dispatch rewrite. Open #47157, #47193 and #59773 change SQL generation, not `Visitor#visit`. #54943 is a slow-query-generation issue.

## Reproduction

Extract [raw.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/arel_dispatch/raw.tar.xz) and run `ruby bench/upstream/arel_dispatch/report.rb raw`. The `empty` directory only selects the no-op control. The candidate Git metadata is the enclosing Lowrail tree, never a Rails source. The retained script loads the same Rails visitor on both sides. Builds as in [OO1](../oo1/build_4010_zjit.sh), Valgrind 3.19 via `script/bench-valgrind` and `script/cpu-census build`. Lowrail `01724de063`, CASA `b584d2e6e6`, CodeTriage `d1868f8634`, generated blog. On the disposable CodeTriage copy remove the obsolete `ActiveSupport.to_time_preserves_timezone` initializer setting and use `/var/run/postgresql` in database.yml before DB setup.

```sh
s=$PWD/.amp/in/orb-backup
here=bench/upstream/arel_dispatch
source bench/upstream/census14/heap.sh
export PATH=$s/pin/bin:$PATH RAILS_TREE=$s/rails VALGRIND_PREFIX=$s/vgc
export TRACE=$s/raw/casa.json PAGES='GET casa case edit,GET supervisors'
mkdir -p "$s/raw" "$s/empty"
for app in casa blog codetriage; do
  script/census setup --corpus censusvisit --ruby "$s/pin/bin" --rails "$s/rails@HEAD" --apps "$app"
  ruby "$here/app.rb" "$app" interpreter count.rb "$s/raw/$app.json"
done
for mode in interp yjit zjit; do
  CENSUS_WARMUP=50 CENSUS_REQUESTS=4 script/cpu-census run --corpus censusvisit --apps casa \
    --ruby "$s/pin/bin" --modes "$mode" --label aa --aa --only "$PAGES" --out "$s/ir-$mode"
done
script/upstream-bench --base "$s/rails" --candidate "$s/empty" --gems '' --out "$s/raw/price" \
  --modes interp,yjit,zjit --valgrind "$s/vg" -n 100 --warmup 150 "$here/replay.rb"
for side in rails empty rails; do
  UPSTREAM_BENCH_TREE=$s/$side "$s/master/bin/ruby" --zjit --zjit-stats-quiet \
    --zjit-exec-mem-size=512 --zjit-mem-size=1024 "$here/stats.rb"
done
bash "$here/timing.sh"
```
