# ACP1: give Arel's composite collector one shape (2026-12-16)

The CodeTriage job clears the pricing gate on Ruby 4.0.10 without a JIT. The blog index does not. The coordinator parked ACP1 on December 18 without wall timing. [Fork](https://github.com/thomasklemm/rails/commit/7b0d638c7046c03695eaeb0ba39b8c3e9d4e0e0d), [queue draft](../pr-queue/items/ACP1.md), [prices](pricing.tsv), [raw runs](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/acp1/raw.tar.xz). All CPU costs are Callgrind instructions (Ir), never time. No wall run on this a1.large orb.

## The job confirms the interpreter saving on the pin

Positive means fewer instructions. The replay column is the saving on six queries in isolation (base twins identical), not a prediction interval. Whole job compares the branch file to the mean of two main runs. A/A is the absolute difference between those runs divided by their mean.

| Ruby | Mode | Replay Ir saved | Whole job Ir saved | Whole job % | A/A % |
| --- | --- | ---: | ---: | ---: | ---: |
| 4.0.10 | Interpreter | 48,484 | 51,678 | 0.444 | 0.005 |
| | YJIT | 53 | 711 | 0.012 | 0.008 |
| | ZJIT | 6,863 | 215,182 | 2.251 | 0.049 |
| Master | Interpreter | 50,083 | 28,494 | 0.235 | 0.376 |
| | YJIT | −11 | rejected | | |
| | ZJIT | 33,966 | 1,015 | 0.016 | 0.010 |

The 4.0.10 ZJIT result is **not attributable** at that size. The branch allocated about 12 more objects per job than either base, and the change dwarfs the replay. Master interpreter also varied in objects between base runs. Master YJIT compiled five blocks in both the first base and branch windows. No claim for that cohort. Master ZJIT did not reproduce the replay's magnitude either. All replay windows passed the JIT gate. The only non-flat query window was the additional combined `mix` in the second SQLite YJIT candidate on 4.0.10, excluded from the prices.

Blog index replay saved 7,034 / 32 / 417 Ir on the pin and 7,105 / 72 / 4,646 on master (interpreter / YJIT / ZJIT, A/A zero). The interpreter estimates are 0.075% and 0.072% of the page, inside 0.100% and 0.153% A/A. The sampled JIT page twins failed the flat gate. A separate short totals cohort puts 4.0.10 YJIT at 0.001% vs 0.223% A/A and master ZJIT at 0.086% vs 0.137%. No valid denominator for the other two JIT cells.

## Only part of census 14's 0.97% is dispatch

[Cluster 5](../../../docs/upstream/rails-main-census-2026-11-30.md) matches every `Arel::Collectors::` self frame. The [matcher](../census14/clusters.rb) excludes visitor frames but charges C work to its Ruby caller. The full [interpreter](../../../docs/upstream/data/rails-main-census-14/clusters-c14m-interpreter.txt) and [YJIT](../../../docs/upstream/data/rails-main-census-14/clusters-c14m-yjit.txt) means were 0.972% and 0.387%, reaching ≥0.1% on 57/71 and 23/31 workloads. Their twins were 0.939% and 0.382% (different flat YJIT sets).

[cluster.rb](cluster.rb) reads both compact labels. They omit methods below 5,000 Ir per workload, so these are partial contributions to the original mean, not a renormalized split. `Composite#<<` accounts for 0.339/0.024 percentage points, `PlainString#<<` including buffer growth 0.303/0.200, and `Bind#<<` (returns self) 0.035/none retained. The cluster also includes constructors, bind handling, flags, values and `SubstituteBinds`. The saved caller files cover other blog actions. [count.rb](count.rb) traces the job and index directly outside measurement, twice for ten operations after 20 warmups on each Ruby.

## What one query buys

Rails main `ea577ca7db825e3cd8182601eed7b7d83190bd05`, Ruby 4.0.10 `a704b7cd95` and master `ca38823474`. [measure.rb](measure.rb) captures the actual ASTs and checks that compiling, replaying the visitor's collector calls, and directly building the SQL and bind array give the same result. Two posts each have one comment. Both adapters give the same counts.

| Operation | Compiles | Composite `<<` | Single / batch binds | SQL string `<<` | Bind `<<` | Counted calls |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Find by id, statement cache miss | 1 | 14 | 2 / 0 | 16 | 14 | 56 |
| Same find, hit | 0 | 0 | 0 / 0 | 0 | 0 | 0 |
| Where by title and state | 1 | 17 | 2 / 0 | 19 | 17 | 66 |
| Inner join, filter comment id | 1 | 24 | 1 / 0 | 25 | 24 | 83 |
| Preload comments | 2 | 12 + 13 | 1 / 1 (two values) | 13 + 14 | 25 | 98 |

Counted calls sum `<<`, `add_bind(s)`, `value` and flag writers across all three receivers, excluding construction and private reads. `SQLString` inherits the append from `PlainString`. Each compilation also creates three collectors. The `find` price repeats compilation of the miss AST, not a database round trip.

In [pricing.tsv](pricing.tsv), `compile` includes visiting the tree, `replay` uses the same fragments and placeholder block without visiting, and `buffers` appends the resulting strings and accumulates the same binds directly. The two residuals approximate visitor work and collector overhead respectively. They include differences in dispatch, placeholder generation, indexing and JIT compilation decisions. Neither residual is a removable budget. `shape saving` compares only replay on the two trees, positive means fewer Ir. Subtract the empty window, average two runs per arm, sum both preload queries before taking spreads. A/A columns are absolute differences. Reject windows with changed JIT counters. Fixed heap and hash seed, 600 warmups, two conditioning windows and 100 iterations per measured window. Example from repo root:

```sh
ACP_WARMUP=600 ACP_N=100 bash bench/upstream/acp1/run.sh "$base" "$ruby_bin" "$cpu_census_prefix" "$out" postgresql interpreter "$head"
ruby bench/upstream/acp1/report.rb raw > pricing.tsv
```

The first isolated setup installed the initializer **after** schema and seed queries and instrumented real collectors with singleton methods. It priced a two-bind SQLite where at 330 Ir extra on 4.0.10. Do not treat that as a branch comparison. Loading each tree from startup and counting on separate copies instead saved 3,574 Ir (long check, A/A 3 Ir). `diagnostics/late` and `diagnostics/clean40` preserve both. Earlier TracePoint and warmup experiments in `diagnostics` are not evidence for JIT claims.

## Both readers run before the flags are set

[The adapter](https://github.com/rails/rails/blob/ea577ca7db825e3cd8182601eed7b7d83190bd05/activerecord/lib/active_record/connection_adapters/abstract/database_statements.rb#L35-L87) sets retryability, then preparability for ordinary prepared queries. Statement cache construction skips the latter. The [private readers](https://github.com/rails/rails/blob/ea577ca7db825e3cd8182601eed7b7d83190bd05/activerecord/lib/arel/collectors/composite.rb#L9-L44) also run **inside** `retryable=` before it writes the flag. The benefit does not require alternating statement types: [history.rb](history.rb) shows a saving of about 3,203 Ir at 17 appends on 4.0.10 interpreter even for prepared queries alone (A/A zero). At zero appends a cache-only collector costs 49 Ir more. Without either flag, a standalone empty collector costs 258 Ir more (A/A zero). The adapter always sets retryability for these paths.

CodeTriage `d1868f8634` performs `SendSingleTriageEmailJob` on PostgreSQL, including issue assignment, not email rendering or delivery. Six compilations, 221 ordinary appends, 15 single binds and 25 retryability writes. SQLite blog `dfb83f5fb7` renders GET articles with three compilations and 32 appends; warm GET article has none. Both twins and pins agree. The `<<` trace sees all four fields throughout the warmed job. [page.rb](page.rb) replays message order and byte lengths with anonymous strings, stand-in bind values and adapter placeholders. It models initial preparability, not every flag write or the AST. It includes a statement cache miss in warmup only. `script/upstream-bench` uses two base runs and one candidate. `replay40` and `replaym` select [the pricing control](shape.rb); `head40` and `headm` use actual trees. Example:

```sh
ACP_TRACES=$PWD/raw/traces script/upstream-bench --base "$base" --candidate "$head" --gems '' --ruby "$ruby_bin/ruby" --valgrind "$vg" --out "$out" --modes interp,yjit,zjit --names Main,Init --preload "$fixrand" -n 200 --warmup 300 bench/upstream/acp1/page.rb
```

`pages` and `totals` hold census A/A, not A/B. `requests` is the pre-build 25-job control: 11,462,074 / 11,464,537 vs 11,411,910 Ir, −0.448% against 0.021% spread, equal allocations, no GC. That was enough to build. [request.sh](request.sh) runs a separate five-job window after 200 warmups plus JIT conditioning, loading the entire collector file from the respective tree after boot. `whole` uses A/B/A, fixed heap and a long sampling interval. Pin arguments `40` and `m`, mode `interpreter`, `yjit` or `zjit`. Census copies `censusacp` and `censusacpm` use the local Rails git pin, local PostgreSQL socket, removed obsolete timezone setter and frontier overlays on master (including omitting bluecloth and rbtrace). `jobs` records failed interval-zero setup: the sampler returns an integer instead of a profile there.

## Exactness and ownership

The two assignments send no messages. They do not set flags on the children, bypass an existing setter, move configuration reads, change load order, convert inputs, copy results or touch callback order. [probe.rb](probe.rb) covers checklist 1–8 with standalone requires, an extended child, singleton writer and missing-method traps, String and Array subclasses with conversion traps, mutation and suspension inside mapping, live return identities, frozen arguments and buffers, and an exception in placeholder generation. Both pins agree on calls, results and exceptions except for reflection: a new collector now lists the two nil fields, including in `FrozenError`'s receiver inspection. Explicitly invoking private `initialize` again or assigning the private fields in a subclass before `super` would now reset them. No Rails caller does that. No guard or public API change.

[suite.rb](suite.rb) uses the adapter's `test/cases` set. `ACP_BASE` points to the base composite file, loaded in an isolated module. Each candidate collector mirrors its calls to that class, feeding it the same callback outputs without evaluating user code twice. Compare SQL bytes and encoding, bind identity and order, and flags. Worker Ractors check results too; only the main Ractor counts them. `tests.sh` in the archive runs the differential and plain suites from `activerecord` on 4.0.10. Setup required the SQLite CLI, inherited Active Model load path and a dedicated PostgreSQL 17 cluster with en_US.UTF-8, peer authentication and the same socket and port for postgres_fdw. Early setup failures included a non-shareable probe closure, missing permissions and three foreign-table reads from the wrong cluster. `before-fdw.log` and `fdw.log` retain the latter and its targeted check.

Plain and shadow suites passed: SQLite 10,769 tests (61 skips), PostgreSQL 11,796 (32 skips). The shadow runs matched 27,364 and 28,922 composite results respectively. RuboCop passed on the changed file. Four fork smoke and tooling checks passed on the measured `e0b27d94`, separate from the local Active Record suites. After [Opus review](https://ampcode.com/threads/T-01a27ff9-76c1-71ca-b47c-29a8184efbd0) only the commit message changed: `rails.patch` and `reviewed.patch` have identical source tree `95333ed36407b604642a28125b0e3ebc8a7412c0` (`trees.txt`). The draft explains the reads inside the writer and uses the branch A/A in its impact field.

Memory boundary: with 100 warmup constructions in a fresh process that **never sets either flag**, `ObjectSpace.dump` reports a 40-byte slot on both 4.0.10 main runs and 80 bytes on the branch (`slots.log`). This is not a per-query memory delta for prepared queries, which already set both fields. The no-flags replay pays 233–272 extra Ir over the four sizes in `worst.txt`.

On December 16 the open Rails path sweep found 18 PRs touching collector or visitor code and one test-only match. The extra row for 54811 exceeded the file preview and had no match on inspection. Only rails/rails#57694 touches the collector implementation, adding array bind handling. No open issue or PR found owns these ivars (`prs`, `search.tsv`, `history.tsv`, `script/ownership ACP1`). The ZJIT work remains separate: headline8 `97593c40ff`, `a4d4def912`, ruby/ruby#18616. No assumption those changes land.
