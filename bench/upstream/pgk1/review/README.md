# PGK1, 2026-12-21

Keep the three calls that eliminate objects. The first two insert wrappers duplicate long signatures without reducing the total. The five-site PR's description overstated both the scope (the busy connection guard can return before `super`) and the saving (a downstream `**kwargs` can still need a Hash). The query cache also affects other adapters. No timing claim in the proposed body.

Trees: `base` 4f118f79db9dd935c3bb722abc7a4356b4591e85, `live` original 923b9c6a508cb9cbfa123c2b6e65c1a6ab6e474a, `rails` shorthand 898aa8f3b4edf1de8f94040a970570cd246bcbf1, `final` 7939ef1d6dc4ea12b3da36518e4f0f8e1db70e7c. The three files on Rails main 53dff17f75 matched base. Ruby 4.0.10 a704b7cd95, built with both JITs, pg 1.7.1, local PostgreSQL 17.12 over Unix socket, x86-64 Intel Xeon Processor @ 2.60GHz (a1.xxlarge).

## One object in verification, another in uncached select or returning insert

`final.txt` is the body source: `EXTRA_QUERIES=1 ruby -I$tree/activerecord/lib:$tree/activemodel/lib:$tree/activesupport/lib script/upstream-bench --worker objects bench/upstream/pgk1/review/query.rb` on core 13, base/base/final per mode, also with `--yjit` and `--zjit`. `master.txt` repeats on 9719c12f93 ZJIT. `objects.txt` is the prior five-site shorthand version (base/base/candidate, Bundler). All per-mode A/A counts agree. Use paired differences: one first-window allocation gives a −0.001 offset in some cells. No offset on the interpreter query rows. The deprecated `exec_insert` runs with deprecation output silenced. Inserts use a temporary table and return `id`.

`isolate.txt`: same interpreter worker with each of the three insert hunks applied separately to base (line 28, 33 or 38). Only line 38 saves an object, on both APIs. The `insert` super goes through `AbstractAdapter`'s query-cache `...` wrapper and `exec_insert` through a deprecation wrapper taking `**kwargs`. Do not infer net objects from the caller's bytecode alone.

## CRuby still builds the Hash

`vm.txt`: run `miniruby [--yjit|--zjit] vm.rb` for each revision printed, with a warm-up count then 10k and 20k windows, bare twice vs explicit. Both bare runs cost one object per call, explicit zero, in all 15 cells. Master `prism_compile.c` in `pm_compile_forwarding_super_node` still emits `newhash` for named keywords without a rest parameter. Ruby 19825 fixed reassigned keyword rest, not this case. The live heads of Ruby 19912 (e0388359c8, Symbol blocks) and 20169 (5724df2dda, setivar profiling) are unrelated. No open Ruby PR found searching zsuper, bare/implicit super and keyword forwarding. A compiler fix could supersede this on future Rubies; today's benefit exists without either JIT.

## Forwarding and tests

`forward.rb` with the same load paths: 329 identical output lines on all four trees in each 4.0.10 mode (`forward.sha256`, one copy in `forward.txt.gz`). Actual adapter methods between subclass and prepended captures. The current locals include converted Arel, resolved sequence and pk, positional defaults and every declared keyword, even omitted ones. No changed signature accepts extra keywords. Both forms pass the same implicit block. Frozen arguments, conversion traps, locked Arel, busy connection, fallback fiber, nil/false, invalid arities and keyword errors included. No new receiver dispatch, iteration, conversion, mutation, configuration read or loading. The two positional-heavy wrappers stay bare in final. `databases.json` and `ruby.json` are `script/min-versions` on final against base, including the shared query cache on other adapters.

Rails RuboCop clean. Flog base to final: `select_all` 22.8 to 23.7, `skip_verification?` 2.5 to 3.2, `_exec_insert` 8.4 to 9.3, `insert` and `exec_insert` unchanged at 8.1 and 7.1. Spelling out the arguments adds local reads to the score, no branches. The uncached call matches its neighbors; the PostgreSQL calls use keyword shorthand like `ensure_connection_ready` and `query_rows`.

Default RuboCop Metrics output identical (67 existing offenses across the files, none in these methods). `hashes.txt` traces one warmed call per path with `hashes.rb`: the Hash at postgresql_adapter.rb:1318 disappears for all three queries, query_cache.rb:280 for the uncached read, and database_statements.rb:38 for the insert. A cache hit does not take either read path. The five-site version also removes the Hash attributed to line 28 but doesn't reduce the total any further.

## Wall time is not the headline

`wall.tar.gz` contains four `script/upstream-bench --wall 30` runs with `query.rb`, base vs `rails` (898aa8f3b4), before dropping the two outer insert edits. Neither timed path calls those methods. `iseq.txt` records SHA256 of Ruby 4.0.10 disassembly with checkout paths normalized: the two timed methods match final. Allocation rows for the body were measured again on final. Each mode ran on its own physical core (logical CPUs 1, 3, 5, 7 respectively for interpreter, YJIT, ZJIT, master ZJIT), concurrently on this orb, with builds and tests also active during part of the run. Treat small timing differences cautiously.

The harness tables report thread CPU. `elapsed.rb wall-*/results.json` after extraction gives `elapsed.txt` from CLOCK_MONOTONIC including PostgreSQL waits, using the same estimator (paired median log ratios, 95% bootstrap intervals). On 4.0.10 uncached `select_all`, interpreter +0.35% and YJIT −0.83% include zero, ZJIT −2.27% [−2.83%, −0.55%], A/A −0.74% [−4.11%, +0.41%]. Separate master ZJIT +0.08% includes zero. No general query speed claim. All JIT counters stayed flat. Reject the interpreter helper timing (A/A excludes zero) and the YJIT query CPU result (same reason).
