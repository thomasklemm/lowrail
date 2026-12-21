# RL1, 2026-12-21

Compared Rails `4f118f79db9dd935c3bb722abc7a4356b4591e85` with `79561d7786bf7b7583ce22eaf750c1fd6e7ccfb8`, a follow-up to `b83220e6a6`. The complete patch is 8 additions and 3 deletions. `Querying` takes the names and indexes from one builder. `Result` compares the names only if every slot has an index. An exact match yields each row with those indexes. Every other case runs the old code, including the `RowLayout#build` identity check. STI still uses `map_rows_by`.

## Why narrow the match?

The builder constructs `names` from the indexes, not from `column_names`. Ignoring `a` in `(id, a, b)` leaves `["id", nil, "b"]` and two indexes. A virtual attribute can instead extend the names beyond the query. Both go through `RowLayout` for `SELECT *`. A duplicate result name cannot match two different builder slots. Extra names still carry the query's types. No cache or copy was introduced: a matching row already passed through `build` unchanged. This matters for mutable query-cache rows (DT1) and avoids a second authority for indexing or types (PGC1). The reviews on those two PRs were Rafael's; no byroot review there. The recent changes to Result introduced slot layouts and typed extra columns, then refined type annotations.

The opened head called `==` on the adapter array and its elements. The probe's array subclass raises there; a String subclass and a singleton `==` can make a different alias match `a`, losing the extra attribute. Calling `eql?` on the builder's ordinary array avoids that dispatch. This relies on adapter arrays enumerating their stored elements in order and String keys obeying Ruby's symmetric `eql?` and `hash` contract. An array that lies about its contents in `each_with_index`, or a String whose hash disagrees with an equal String, is outside that assumption. No support is claimed for inconsistent names and indexes supplied to the internal method independently.

The removed test called a nodoc method with a new argument and compared layouts, including object identity. Main already has the desired observable behaviour, so there is no new public behaviour to specify. Kept the differential instead. `probe.rb` on base and candidate produced 2,377 identical JSON lines (SHA-256 `ad2cc5c0636ed244f4a9a66cbeacada0ec269258dd9643dda26e01015acaab19`) on Ruby 4.0.10 interpreter and YJIT. Run with each `ir/{base,candidate}/Gemfile` as `BUNDLE_GEMFILE` and `ruby -rbundler/setup probe.rb`. The first 27 cases include SQLite selects, aliases, duplicates, STI and `find_by_sql`; then all sequences of 0–4 columns over five names including nil on ordinary, ignored and virtual models. The last seven check subclass, singleton and private prepended dispatch, frozen inputs, exceptions, and suspension and mutation during instantiation. No new implicit conversion, user result adoption, configuration read or require. The model supplies the frozen array, not user input. Standalone `require "active_record"` boots the probe.

SQLite, Ruby 4.0.9, seed 701: result, finder, attributes, inheritance, base, query_cache and column_alias on each revision: 723 runs, 2,130 assertions, no failures or errors. Both skipped `test_sequence_name_with_abstract_class` (SQLite lacks sequences). Rails RuboCop passed both files. With default Metrics limits `map_rows` stays below thresholds; `_load_from_sql` ABC 26.59 to 27.95, length 21 to 22. Flog 5.7 to 14.0 and 32.5 to 34.3 respectively. The increase buys one guarded return and a local so the two inputs come from one builder. No manual loop or second shortcut.

## Measurements

The old `2026-12-21/wall-yjit` row combined two different statistics: the marginal medians rose from 115.62 to 115.88 µs (+0.22%), while the median paired ratio fell 1.05%. Neither is a correction to the other. The one-row YJIT A/A also excluded zero. The original files point at `/home/antigravity` and contain no verifiable orb size. Treat those ten-round times as historical only.

New runs: a1.xxlarge, Intel(R) Xeon(R) Processor @ 2.60GHz. Ruby 4.0.10 `a704b7cd95` for interpreter and YJIT, 4.1.0dev `7bc5bc38c75eccea7475307a0adc71525b039ffc` for ZJIT. Each directory keeps `script/upstream-bench` commands, locks, logs and results. `wall.rb` loads the original benchmark and adds an equal-width last-name mismatch, which pays for a full comparison before doing the original work. The reports labelled `Result#map_rows` actually time `_load_from_sql` with an existing result, not SQL or `map_rows` alone.

* [Callgrind](ir/table.md): one row, 7 to 5 objects. Interpreter 46,636 to 30,412 instructions; YJIT 22,322 to 10,898. Both A/A spreads below 0.01%.
* [Interpreter benchmark-ips](ips/table.md): core 4, best of three, before is the mean of the two baseline bests. Throughput rose 40.2% for one row, 6.9% for twenty and 3.9% for the SQLite relation. It fell 3.6% for the late alias. A/A spreads 0.81%, 0.29%, 2.24% and 0.78% respectively. Use the unrounded rates in `results.json` rounded once to whole calls/s.
* [ZJIT benchmark-ips](ips-zjit/table.md): one row, 366,313 to 701,313 calls/s (+91.5%, A/A 2.57%, all nine windows flat). The differential also produced the same digest under ZJIT on both sides.

`--wall`, core 8, 30 rounds of three fresh processes per mode, six GC-off thread CPU windows per case. These are paired changes. The linked tables retain all intervals, including rejected results. Both JITs were flat throughout. The interpreter SQLite interval included zero, so the best-of-three relation figure stays out of the body. The late alias costs a full list comparison before the same fallback, about 0.32 µs interpreter and 0.17 µs ZJIT by the displayed medians.

| Mode | 1 row | 20 rows | SQLite limit(20) | Last name differs |
| --- | ---: | ---: | ---: | ---: |
| [Interpreter](interp/table.md) | −29.5% | −5.4% | unresolved | +3.3% |
| [YJIT](yjit/table.md) | failed A/A | −11.4% | −3.0% | failed A/A |
| [ZJIT](zjit/table.md) | −51.0% | −16.9% | −1.8% | +3.3% |

All runs used clean trees. The single-commit alternative `4913a9446145088164fbc3ae4aba8947839ff4fa` and the fast-forward head `79561d7786bf7b7583ce22eaf750c1fd6e7ccfb8` have the same Git tree `8fc7d827cfa44802bbf74043e79fdae3e889015e`. Both passed the two fork smoke checks.
