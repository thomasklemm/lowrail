# RM1: merging the default clauses

On Rails `4f118f79db9dd935c3bb722abc7a4356b4591e85`, `Relation::Merger` merges both WHERE and HAVING even if neither relation has HAVING. The change in `WhereClause#merge` returns the shared empty clause only when both arguments are that object. Otherwise it runs the existing union. A union with an empty array still deduplicates the nonempty side.

The benchmarked follow-up `0961c6fa36d126f607b53641cd08a22f3ceea63f` and single commit `9c8e90093dfdc76c6f2c316370b42cf8633d0d62` both have tree `2c41146bd8e82623e73131d217239ab16cf6a630`. Earlier evidence under `../2026-12-21` covers a different change. No whole-request claim carries over.

## Why the other shortcuts went away

`probe.rb` compares 30 receivers × 37 arguments × `merge` and `merge!` in separate Ruby 4.0.10 processes. Load each checkout's `activerecord/lib`, `activemodel/lib` and `activesupport/lib` with `-I` and install sqlite3. The three compressed JSONL files record result identity, ordered keys, flags, extensions, SQL (except frozen relations), both inputs, exceptions and events. Object addresses are normalized. The base and shared outputs match byte for byte (SHA-256 `e620028b7a38d839178f56464df499584b5684e3ff21ca3836eb17247508a197`). The previous PR head `9e559327` differs on 226 rows, including differences in key order alone.

* `extension/reverse`: the receiver's `readonly!` sees limit 3 on base but nil in insertion order. Testing for `:extending` on the argument misses extensions on the receiver. A `blank?` callback or suspended fiber adding a value to the live hash can also raise during iteration.
* `where/stripped`: `only(:order)` removes the keys but leaves the extension. Skipping helpers loses its `select_values` and changes `SELECT posts.id` to `SELECT posts.*`. Its FROM, WHERE and HAVING still apply. Ordinary getters read the same hash, including on collection proxies through their scope. Keeping all the helpers also preserves code that runs after the clause merge.
* No change to the order of `unscope!`, qualification, extension installation, explicit false, `none!` for null relations stripped of WHERE, or self-merges. The matrix includes aliased FROM, duplicate predicates on either side, SQL literals, hashes and procs, loaded and compiled relations, singleton methods, prepends, subclasses, private and dynamic conversions and frozen arguments.

The only new calls are identity checks on Rails' frozen `EMPTY`, never on an argument. The skipped operations read two frozen empty arrays, take their union and build a clause. Both Rails callers discard empty results without a setter. A direct call to the internal `WhereClause.empty.merge(WhereClause.empty)` now returns the frozen singleton instead of a fresh mutable object. No non-default result is shared. A 4 × 4 direct check of the default, an independent empty clause, repeated and distinct strings matched array union. No load or configuration changes: standalone require without Active Support fails at `delegate` on both versions, normal boot succeeds.

SQLite on Ruby 4.0.7, seed 60541: all relation cases including merging, plus `relation_test`, `relations_test` and `null_relation_test`, 1,139 runs, one skip (SQLite expression depth); full adapter suite 10,977 runs, 61 skips. Neither had errors or failures. See `relation.txt.gz` and `sqlite.txt`. Rails RuboCop clean; default Metrics has the same seven offenses outside the method. Flog 8.9 to 11.7 for `merge`, the cost of testing both identities. No new comment or reindentation.

## Instructions and allocations per call

`raw.tar.gz` contains `script/upstream-bench` outputs including commands, locks, A/A and JIT counters. `shared/{interp,yjit}-N` uses `CASE=N` in `merge.rb` (zero-based table order), 3,000 warmups, 2,000 calls minus the zero window, Ruby 4.0.10 `a704b7cd95`. Values are the mean of the two bases and the candidate. All YJIT instruction windows were flat. The PR cites only the two YJIT object rows with stable A/A and a saving. Dashes mark differing object controls. These are merges of prebuilt relations, without executing SQL.

| Case | YJIT objects | Interpreter instructions | YJIT instructions |
| --- | ---: | ---: | ---: |
| `where.merge(where)` | 11 → 9 | 68,494 → 66,855 | 32,866 → 31,769 |
| `where.merge(all)` | 9 → 7 | 54,878 → 53,275 | 25,118 → 24,070 |
| `all.merge(limit)` | – | 54,469 → 50,699 | 26,304 → 24,198 |
| WHERE and HAVING on both | – | 73,987 → 74,441 | 35,134 → 35,200 (noise) |
| WHERE and HAVING only on right | – | 52,676 → 53,681 | 25,443 → 25,431 |

The last case pays for both checks twice without saving any work (+1.9% interpreter, A/A 0.13%). `cg0` through `cg3` are an exploratory private merger helper (`merger-helper.diff`), dropped after a 3.6% interpreter cost with both populated. Ignore its YJIT results: the checkout briefly changed during that pass. The top-level `{interp,yjit}-N` and `pin-*`/`master-zjit` runs tested `empty-predicate.diff` instead. Calling `other.empty?` when the receiver was empty cost 4.1% YJIT instructions with both clauses only on the right. The identity check avoids the delegated call and leaves all non-default clauses alone.

## Timings with GC off

`shared/wall-{r410-yjit,r410-zjit,4.1-dev-zjit}-N` in the archive uses the same case numbers. Both 4.0.10 timing cohorts used the same local build with both JITs enabled. The installed 4.0.10 used for Callgrind lacks ZJIT. Master: `a8a0fb5498801cf769626fcb7a07e074658c49a0`. Intel Xeon Processor @ 2.60GHz, a1.xxlarge. Independent cohorts ran concurrently on separate pinned cores. Each ran `--modes "" --wall 30 --wall-windows 12 --wall-ms 20 --warmup 10000`. Each case had 90 JIT-flat processes. The tool uses thread CPU time per call and also records elapsed times. Changes are medians of paired ratios, not ratios of the rounded times. Each `table.md` has the change and A/A intervals.

| Case | 4.0.10 YJIT (µs) | 4.0.10 ZJIT (µs) | Master ZJIT (µs) |
| --- | ---: | ---: | ---: |
| `where.merge(where)` | 3.83 → 3.69 (−3.4%) | 5.65 → 5.39 (−4.3%) | 4.11 → 3.96 (−3.5%) |
| `where.merge(all)` | 2.74 → 2.63 (−4.4%) | 3.84 → 3.61 (−5.8%) | 2.66 → 2.50 (−5.8%) |
| `all.merge(limit)` | 3.02 → 2.67 (−11.4%) | 3.88 → 3.41 (−12.2%) | 3.10 → 2.74 (−11.5%) |
| Both populated | A/A failed | noise | 4.33 → 4.31 (−0.6%) |
| Only right populated | noise | 3.48 → 3.51 (+1.0%) | noise |

The cost in the last row on 4.0.10 ZJIT is real in this cohort (95% interval +0.3% to +1.6%, A/A −0.3% to +1.3%). Both checks run for both clauses, and neither union goes away. This is the trade-off for keeping the optimization to one guard. The broader empty-predicate variant cost 3.5% on master ZJIT in that case. No time claim in the PR.
