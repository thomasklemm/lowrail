# A chained `map` also changes strict lambda calls

Reviewed [2038843f07](https://github.com/ruby/ruby/pull/21021) against parent `8fc578a370` using [the same builds](../README.md). These examples use a fresh enumerator each time. [Outputs](repro.txt):

```ruby
h = { a: 1 }
h.flat_map.find(&->(pair, x = nil) { pair == [:a, 1] }) # [:a, 1] on base, nil on head
h.flat_map.map(&->(k, v) { v })                       # ArgumentError on base, [1] on head
```

The second case needs neither optional arguments nor `find`. A [method](method.txt) works too: `def v(k, v) = v; h.to_enum(:flat_map).map(&method(:v))`. The change affects all four inner operations with `to_enum`. `count` without a block returns a number, so use `to_enum(:count)` explicitly.

[Ruby 4.0.10](precedent.txt) already returns `[1]` through `each`, `all?` and `find` with the same strict `map` lambda. The optional case can break working code: `h.flat_map.find(&->(pair, x = nil) { pair.first == :a })` returns `[:a, 1]` on 4.0.10 and base but raises `NoMethodError` on head. Rafael's note covers that argument change. Opus confirmed the numbers and examples and recommended no unsolicited comment. Keep the optional case as a compatibility test before deciding whether to generalize this optimization.

## Why the outer block matters

Line numbers below refer to the parent except where marked. `vm_eval.c:1621–1642` sets `IFUNC_YIELD_OPTIMIZABLE` for `RB_BLOCK_NO_USE_PACKED_ARGS`. `proc.c:1919–1956` trusts that flag, or falls through to minimum arity > 1 for an unflagged C handler. `hash.c:3442–3487` then yields two arguments instead of a pair.

* `find` flags even its slow callback (`enum.c:391–394`). With two arguments `find_i` repacks them, then `enum_yield` forces block argument handling (`enum.c:55–72,351–358`, `vm.c:2076–2078,2122–2125`). The optional lambda loses strict argument handling and destructures the pair.
* `map` passes its block's arity to a C handler (`enum.c:671–672`, `vm_eval.c:1646–1660`). The inner method sees minimum arity two, not the lambda. Its callback forwards two arguments to `collect_i`, which yields them to the lambda. Checking just the flag would miss this case.
* A literal `|a,b,*c|` qualifies because its minimum is two (`proc.c:1834–1842`). `&proc` with the same parameters fails the separate `min != max` check. On eight entries the literal went from 18 to 10 objects and the proc stayed at 18. Values matched. Neither direct lambdas nor symbols qualify.

`count_iter_i` tests the block result, and `filter_map_i` and `flat_map_i` overwrite `i` with it (`enum.c:257–265,547–555,678–691`). Base `find_all_i` packs before yielding (`481–489`). Only the head has `find_all_i_fast` (`enum.c:484–491`): after a truthy yield it replaces `i` via `ENUM_WANT_SVALUE`. Zero values become nil, one keeps identity and multiple values get a fresh array (`55–63`). Mutating one returned pair did not change another or the source key. A single yielded array retained identity.

## Reproduction and scope

Run [shapes.rb](shapes.rb) with each Ruby, no flags, `--yjit`, `--zjit`, and `--zjit --zjit-call-threshold=1`. Compare `ruby shapes.rb` output with the decompressed [base](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/base.txt.gz) and [head](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/head.txt.gz). Of 810 rows, only 20 differ: `find` and `detect` with optional or strict lambdas and `map` with a strict lambda, for each of four methods. The [digests](digests.txt) in each group are for shapes then extrema. Every mode agrees within each build.

The local `pb1-enum-local` build applies [direct.patch.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/direct.patch.gz), then [follow.patch.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/follow.patch.gz) to `2038843f07` with `gzip -dc FILE | git apply -`. The first declines C block handlers at the four new sites only. It leaves `Hash#each` free to optimize the callback from a direct Ruby block. The combined build matches base on all 810 rows and keeps the direct savings. This conservative guard also skips safe chains. Test it further before proposing code. The second patch explores independent follow-ups. [All 1,093 short inputs](extrema.rb) gave [identical results](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/extrema.txt.gz) on all three builds in all modes, including ties and odd lengths.

Rebuilt `make -j8 ruby` with just the first patch. With `--disable-gems`, [all four output hashes](guard.txt) match base. The [head/guard/head control](guard-objects.txt) for `pairs.rb` with the same flag preserves all 18 allocation counts.

## Follow-ups are separate from the compatibility question

[Raw interpreter counts](objects.txt) from `ruby -v script/upstream-bench --worker objects bench/upstream/pb1/ruby/review/pairs.rb`, base/head/base then head/local/head. Both controls matched. [Eight entries](pairs.rb) in value order 0,7,1,6,2,5,3,4. `flat_map`, `filter_map`, `count` and `find_all` selecting none went from 10 to 2 on head. `find_all` selecting half went to 6, selecting all stayed at 10.

| Method | Objects, head to local | Scope and base source |
| --- | ---: | --- |
| `find_index` | 10 to 2 miss, 4 to 3 first hit | Block callback ignores `i`; value search needs it (`enum.c:405–430,457–478`). |
| `sum` | 8 to 0 | Inherited, but ordinary Hash uses `rb_hash_foreach` directly. Yield key/value before accumulation; leave overridden `each` alone (`4738–4796,4879–4891`). |
| `min_by`, `max_by` | 10 to 3, 10 to 4 | Pack on improvement, excluding the `n` variants (`2710–2726,2766–2800,2840–2856`). Savings depend on order. |
| `minmax_by` | 11 to 8 | The first of each comparison pair must survive the next yield in this design. Pack the second only if it wins. Keep ties and comparison order (`2858–2924,2951–2969`). |
| `reject` | 1 to 1 on Hash, 10 to 6 on `h.each` | Hash overrides it (`hash.c:2926–2936,7863`); only Enumerable can defer packing until retained (`enum.c:589–597`). |
| `partition`, `group_by` | 13 and 12 unchanged | Both keep every input (`1100–1113,1158–1175`); no prototype. |
| `tally_by` | absent | No such method here. `tally` counts packed elements (`1237–1242,1291–1303`). |

Only `reject` has a Hash override among the existing methods in the table. `find_index` is the smallest follow-up. The rest don't belong in a compatibility comment. Head `test/ruby/test_enum.rb:1433–1502` already covers a Hash subclass including `find_all`, distinct selected arrays and allocations. Add chained strict and optional lambda tests first, then a literal rest case. `benchmark/enum_tally.yml` provides a `prelude`/`benchmark` precedent for an optional hash benchmark. No ZJIT-only discrepancy surfaced.

## Suites

`make test-all TESTOPTS=-j6 TESTS='ruby/test_enum.rb ruby/test_hash.rb ruby/test_enumerator.rb'` ran 486 tests, 5,036 assertions without skips or failures on head with `RUN_OPTS='--disable-gems'` and `RUN_OPTS='--disable-gems --zjit'` (`rp-focus-*`) and on the local interpreter (`rp-local`).

With `TESTS=ruby/`, base and both head modes failed `test_handle_interrupt_masks_sigint` (`rp-all-*`). The orb inherited `SIG_IGN`: `ruby -e 'p Signal.trap(:INT,:DEFAULT)'` printed `"IGNORE"`. With `env --default-signal=INT make test-all …` it started at `"DEFAULT"`. [Interpreter](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/rp-default-interp.log.gz) and [ZJIT](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/pb1/ruby/review/rp-default-zjit.log.gz) each ran 12,071 tests, 76 skips, no failures or errors. No test exclusions added.
