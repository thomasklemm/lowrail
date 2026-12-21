# PB1: hash predicate expansion

## Stock hash iteration on the amended head

`4dcb9074fce367a4128973695000bcd8a697e965` removes only the trailing `nil` from the first squash. Both `Hash` and `ActiveSupport::HashWithIndifferentAccess` use `Hash#each`, which ignores the block result. We chose not to preserve the result for custom iterators that depend on it. The [nonstandard iterator](iterator.rb) deliberately stops on a truthy result. With MRI's `flat_map` it sees `nil`; with the amended helper it sees the accumulator, stops after `published` and drops `author_id` (two rows instead of one). This is an accepted difference, not a JIT issue.

Compared with `36738ab77f`, `probe.rb` with and without `--indifferent` gave the same [89 results](probe.jsonl) on Ruby 4.0.10 under the interpreter, YJIT and ZJIT. [SQLite](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/recheck/amend-sqlite.log.gz) ran 3,026 tests and 9,963 assertions with no failures or errors and one large-tuple skip. The [allocation recheck](amend-objects.txt) ran `script/upstream-bench --worker objects bench/upstream/pb1/2026-12-21/pb1_bench.rb` under the 4.0.10 interpreter, base/head/base. The PR's rounded counts still hold. The helper now passes the default method length check, and Rails RuboCop is clean.

[PostgreSQL 17](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/recheck/amend-pg.log.gz) ran 3,034 tests and 9,983 assertions with no failures or errors. The large tuple test passed there. Its one skip, an ordered recursive CTE, passed on SQLite.

## Earlier variant with an explicit nil

The instruction and timing results below apply to the previous variant only.

Rails `4f118f79db9dd935c3bb722abc7a4356b4591e85` vs `5b8929ba6730f1de5bb22ab07113c6d4df2ac911`.
The original branch gained a second commit (`b4d3042`) before checkout. It fixed the indentation but still handled through associations separately. Neither the earlier measurements nor the earlier review covers this follow-up.

The [published squash](https://github.com/rails/rails/pull/60807/commits/05f3cbca480f1040c0ca90bc048f6c286c047dfb) on `36738ab77f7109e2a878470c2e5090e29d31a239` has a byte-identical diff. To reconstruct the measured candidate, apply that diff to `4f118f79db`; the resulting tree is `6f357d6bfb8fa43a3d46bd9f9c8b101ef68dcf2c`. The newer Rails base includes unrelated changes, so the measured pair uses the same older base on both sides.

## One changed line in the expansion logic

Pass the hash to a private iterator. Yield each key and value directly. Concatenate an array result or its implicit conversion, otherwise append the predicate. Give the iterator `nil` back, as MRI's `flat_map_i` does: an overridden `each` can otherwise read and mutate the accumulator. Return a fresh array. This leaves the through association's `next` and the original recursion, joins and grouping in place. Collecting everything and flattening at the end would delay `to_ary` past the next entry.

The new helper isolates the iteration cost. `flog -a` gives `expand_from_hash` 157.3 on both sides and `flat_map_attributes` 7.2. With default RuboCop Metrics, ABC 88.16 → 87.78, cyclomatic 29 → 28, perceived 33 → 32, length 59 → 59. The helper's only default method warning is length 11/10. The Rails RuboCop config reports no offenses.

## Checks

Run `ruby -rbundler/setup probe.rb` with each side's `BUNDLE_GEMFILE` from the benchmark. The [89 results](probe.jsonl) match byte for byte on Ruby 4.0.10 under the interpreter, YJIT and ZJIT. The single-commit version on `36738ab77f` gives the same output on the interpreter. On master `a8a0fb5498801cf769626fcb7a07e074658c49a0` with ZJIT both sides match too (SHA-256 `e1c2a1f096675caf71ec99f096ba0a004ffee691e1fbdbd6077af69f230031a6`); only Ruby's invalid-conversion message differs between pins ("into" instead of "to").

The probe requires Active Record directly and exercises real SQLite models. It checks SQL, executed associations and aggregates, tuples and malformed tuples, block forwarding, `NO_MATCH`, and a registered handler. Results include frozen Array subclasses and nested identity, singleton, private, extended, prepended and missing conversions, nil, exceptions, mutation, suspension and a Hash subclass that checks the block return. No code moves configuration reads or requires. This assumes a normal hash iteration contract: Rails doesn't promise to run an application's custom implementation of `flat_map`.

From `activerecord`, Ruby 4.0.7 with the component test bundle, run `bin/test test/cases/{relation,associations,associations_test.rb,relations_test.rb,relation_test.rb} --seed 6924 --verbose`. SQLite (`ARCONN=sqlite3`): 3,021 tests, 9,947 assertions. PostgreSQL 17 (`ARCONN=postgresql`, disposable `pg_virtualenv`): 3,029 tests, 9,967 assertions. No failures or errors. SQLite skips the large tuple list; PostgreSQL skips the ordered recursive CTE. Each passed on the other adapter.

On the first squash, [SQLite](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/recheck/sqlite3.log.gz) ran 3,026 tests with 9,963 assertions and [PostgreSQL](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/recheck/postgresql.log.gz) ran 3,034 with 9,983 assertions. Same skips, no failures or errors. [The iterator control](iterator.rb) returned one post on both sides. The original probe with a custom iterator is in Lowrail commit `587a0cd403`.

## Measurements

`script/upstream-bench` on an a1.xxlarge, Intel Xeon @ 2.60GHz. Ruby 4.0.10 built with YJIT and ZJIT. The [Callgrind run](ir/table.md) uses 2,000 warmup calls and 1,000 measured calls minus a zero-call control; [20 keys](wide/table.md) is the reviewer's interpreter stress case. The helper reads like `flat_map` at the call site (L1). For one and two keys the instruction savings exceed A/A on both engines. The interpreter spends slightly more instructions on the widest case. The PR uses interpreter objects only: YJIT's one-key allocation controls disagreed (5.968 vs 5.999).

| Keys | Interpreter objects | Interpreter instructions (A/A spread) | YJIT instructions (A/A spread) |
| ---: | ---: | ---: | ---: |
| 1 | 6 → 4 | 38,244 → 37,806 (0.17%) | 14,927 → 13,758 (0.18%) |
| 2 | 10 → 7 | 76,843 → 76,417 (0.24%) | 27,891 → 26,256 (0.33%) |
| 20 | 82 → 61 | 726,520 → 727,608 (0.02%) | not measured |

## Time per call with GC off

The `--wall` cohorts ran serially on core 1, 30 rounds of two base processes and one candidate, 5,000 warmup calls, 12 windows targeting 8 ms each. All 90 processes per engine were JIT-flat. The tool's tables report thread CPU time: [4.0.10 YJIT](yjit/table.md), [4.0.10 ZJIT](zjit/table.md), [master ZJIT](master/table.md). Each pair uses one Ruby build.

These are [elapsed times](elapsed.txt) from the same windows, using the same tenth-percentile estimator and bootstrap. Every A/A interval includes zero and every change interval excludes it. The first three rows expand prebuilt hashes. The last constructs a relation without executing SQL.

| Input | 4.0.10 YJIT | 4.0.10 ZJIT | 4.1.0dev ZJIT `a8a0fb5498` |
| --- | ---: | ---: | ---: |
| One key | −25.33% | −7.70% | −17.75% |
| Two keys | −16.14% | −4.55% | −14.52% |
| Five keys | −7.16% | −2.24% | −7.91% |
| `Post.where(published: true)` | −5.24% | −3.23% | −6.29% |

[Raw runs](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/recheck/raw.tar.gz) include all five output directories with scripts, lockfiles, commands, logs and JSON. Extract here and run `bash elapsed.sh {yjit,zjit,master}/results.json` to reproduce the elapsed estimates and 95% intervals.
