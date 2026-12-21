# Ruby’s `flat_map` change saves one object per condition

Compared [Ruby 2038843f07](https://github.com/ruby/ruby/pull/21021) with its parent `8fc578a370e43ebe7ce548f4d640908971ae757a`, which is also its merge base with master. Both builds used `./autogen.sh`, `./configure --prefix=… --enable-yjit --enable-zjit --disable-install-doc`, `make -j8` and `make install` on the same a1.xxlarge. Both used unmodified Rails main `bab834bd0297ed5c841acd6cdf202ca1dda29019` and the same installed gems.

[Objects per call](objects.txt), base → `2038843f0711ae159fdd080d2b396ec7dc662a7d`. The two base processes agreed in every cell. No elapsed times measured.

| Call | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: |
| `expand_from_hash`, one key | 6 → 5 | 6 → 5 | 6 → 5 |
| `expand_from_hash`, two keys | 10 → 8 | 10 → 8 | 10 → 8 |
| `Post.where(published: true).to_sql` | 32 → 31 | 33 → 32 | 32 → 31 |
| `Post.where(published: true).load` | 68 → 67 | 70 → 69 | 68 → 67 |

[The benchmark](bench.rb) uses prebuilt string-keyed hashes for expansion. Each full call builds a fresh relation. SQLite runs in memory with the query cache off and returns one of two posts. Run from the repository root with the paths in `rp.gemfile` and its lock adjusted to the Rails checkout, and `BASE` and `HEAD` set to the installed Ruby executables:

```sh
out=bench/upstream/pb1/ruby
unset RUBYOPT RUBY_YJIT_ENABLE RUBY_ZJIT_ENABLE
export BUNDLE_GEMFILE=$PWD/$out/rp.gemfile BUNDLE_FROZEN=true UPSTREAM_BENCH_WARMUP=20000
for mode in --disable-yjit --yjit --zjit; do
  for ruby in "$BASE" "$HEAD" "$BASE"; do
    "$ruby" "$mode" -v -rbundler/setup script/upstream-bench --worker objects "$out/bench.rb"
  done
done
```

After warmup the worker disables GC, subtracts allocations over 1,000 calls from those over 2,000 calls and divides by 1,000.

## Both Ruby builds preserve the subclass’s predicate order

Run [order.rb](order.rb) and [the 89-case probe](../recheck/probe.rb) with `-rbundler/setup` in each mode. [All six runs](differential.txt) gave [identical probe output](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/probe.jsonl.gz) and put `author_id` first only for the subclass. The [closed Rails patch](closed.txt) at `4dcb9074fc` on the base Ruby put `published` first both times. The earlier differential missed this override of `flat_map`.

From `activerecord` with `BUNDLE_GEMFILE` pointing to `rp-test.gemfile`, run `ARCONN=sqlite3 bin/test test/cases/relation/{predicate_builder,where*}_test.rb --seed 6924 --verbose`. [Base](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/base-tests.log.gz) and [head](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/head-tests.log.gz) matched by test name and outcome: 253 runs, 504 assertions, no failures or errors. Both skipped the large tuple list.
