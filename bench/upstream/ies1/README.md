# IES1: most of the read has to stay (2026-12-15)

Hold at pricing. Even deleting the entire state check would save an estimated **0.037% of blog GET article in the interpreter and 0.013% under YJIT** on Ruby 4.0.10. The same page's census A/A spreads are 0.129% and 0.069%. Deleting the check would break reads before the first write.

[Census 14's cluster](../census14/clusters.rb) includes `.context`. The method alone averages [0.902%](../../../docs/upstream/data/rails-main-census-14/hot-method-interpreter.txt) and [0.705%](../../../docs/upstream/data/rails-main-census-14/hot-method-yjit.txt) of self instructions over the respective workloads. That includes finding the current thread or fiber and looking up the key.

## Where the 67 reads come from

Rails main `a3781b6721e5994fb1cb74ddfc94a137a07688c0`, production census blog, SQLite, article and comments rendered as HTML. [count.rb](count.rb) counts calls separately from pricing. Use `script/census setup --corpus censusies1 --apps blog` with that Rails checkout and Ruby 4.0.10, then run `bundle exec ruby ../../bench/upstream/ies1/count.rb` in the copy with its census Gemfile and `CENSUS_RAILS_SHA` set. Repeat with `CENSUS_LOGGING=generated`. Five warmups, then two batches of ten per workload. Both batches agree on the HTML page; the write and job counts can vary.

| Immediate caller group | Census `:fatal` | Generated `:info` |
| --- | ---: | ---: |
| Connected stack (role 4, shard 4, preventing writes 2) and connection handler (4) | 14 | 14 |
| Used pools, including five via `query_cache` | 12 | 12 |
| Scope registry | 9 | 9 |
| Logger level and tags | 7 | 18 |
| Adapter prepared statements and instrumenter | 6 | 6 |
| Notifications registry | 5 | 5 |
| Runtime stats | 4 | 5 |
| Query cache enabled by default | 3 | 3 |
| Execution context (one via `current_attributes_instances`, one via `[]=`) | 2 | 2 |
| Local cache, Action Text, Turbo, async tracker | 5 | 5 |
| Total | 67 | 79 |

Of those, executor callbacks account for six at run and seven at completion in each configuration. The wrapper's own active check uses `key?`. At `:fatal`, GET article edit has 45 reads, GET articles 75, PATCH article.json 102. [Archive](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/ies1/raw.tar.xz): `fatal.tsv` and `generated.tsv` group rows by workload, batch and total; detail columns are reads per operation, file, line, caller, key class, hit/miss, parent and executor phase.

## Price of 13 reads minus the control, divided by 13

[run.sh](run.sh) runs `script/upstream-bench` on the same clean checkout in both arms. The Active Support subdirectory selects the synthetic controls in [price.rb](price.rb). `full` subtracts an empty block. `guard` subtracts a read that assumes a populated state, retaining the same receiver, scope lookup, accessor and `[]`. These are cost probes, not patches. The batch mixes ten Symbol hits, two Symbol misses and one String hit (page: 54/8/5). Default thread isolation, fixed heap and hash seed. Both source builds used `--enable-yjit --enable-zjit`, `optflags=-O3`. All instruction A/A spreads were zero; all JIT windows were flat. No allocation or time claim.

| Ruby | Mode | Ir/read | Ir for 67 reads (estimate) | Guard Ir/read | Guard Ir/page (estimate) |
| --- | --- | ---: | ---: | ---: | ---: |
| [4.0.10 a704b7cd95](cg40.json) | interpreter | 874.3 | 58,581 | 49 | 3,283 |
| | YJIT | 363.2 | 24,336 | 10 | 670 |
| | ZJIT | 399.5 | 26,764 | 17 | 1,139 |
| [master f091c166c1](cgm.json) | interpreter | 959.0 | 64,253 | 59 | 3,953 |
| | YJIT | 387.3 | 25,950 | 10 | 670 |
| | ZJIT | 284.9 | 19,090 | 5.7 | 381 |

The [census 14 labels](../../../docs/upstream/data/rails-main-census-14/labels) give `c14m` / `c14m2` page totals of 8,869,048 / 8,857,624 Ir and 5,093,595 / 5,090,087 Ir respectively. Use the first as denominator. These are estimates against an earlier Rails main on the same Ruby release, not a request A/B. No matching master or ZJIT denominator. Even [Casa's 2,031 reads](../census13r/data/counts/count-casa.txt) on GET casa case edit imply about 0.074% of 134.83M Ir in the interpreter. That exceeds this page's own 0.013% A/A, but stays below the [census p90 of 0.25%](../../../docs/upstream/data/rails-main-census-14/cpu-aa-main.txt). The estimate is optimistic, not a bound on other designs.

## Why stop here

`@scope` already selects Thread or Fiber at configuration time. The current context and its state can change independently, including when Live installs and restores a copy. A cached receiver or state would need to survive isolation switches, fork and reload without retaining stale data. Safe navigation still needs a nil check and would dispatch on `false` where main returns nil. No repeated lookup inside the helper warrants new machinery. Revisit if a caller can avoid a group of reads without crossing user code.

Checked the five open Rails diffs on December 15. None edits the helper: #59867 toggles Live thread-local copying, #58775 resets tagged logging's thread key, #58600 tracks interlock ownership via `.context`, #59139 restores the scope registry at executor boundaries and #58648 wraps Live actions in the executor. No Rails branch, suites, differential, review or upstream action at this gate.
