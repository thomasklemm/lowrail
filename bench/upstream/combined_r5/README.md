# Combined effect, round 5 (2027-01-01)

Scripts and inputs for round 5 of
[combined-effect](../../../docs/upstream/combined-effect.md#round-5-our-performance-prs-on-rails-main-2027-01-01), which
has the results. Everything runs on Ruby 4.1.0 (`script/install-ruby 4.1.0`).

## Trees

* `prs.tsv`: our 125 merged rails/rails PRs, each with its kind (`perf`, `fix`, `docs`, `test`) and, for `perf`, how it
  was reverted. Only `perf` is reverted. Fixes, docs and tests stay in both trees.
* `without.patch`: main to the tree without our performance PRs (67 reverts). `clean.patch`: main to the tree without the
  50 that revert on their own with no conflict in library code.

The measured commits are local, because a Rails commit with 67 reverts has no place upstream. The patches reproduce
their trees:

```sh
git clone https://github.com/rails/rails.git rails-canon && cd rails-canon
git checkout 789de24219c651d2d425fbf6b7985708c5047858
git apply --index ../lowrail/bench/upstream/combined_r5/without.patch
git write-tree   # 921d9605e9495f3195ad20881e9f8d29d43476aa, the tree of b8630fc469
```

## Runs

`arm.sh PHASE APP ARM` measures one process. It restores the app's database first (`db.sh`), clears the environment and
sets a 64 MiB initial heap. Arms: `w`, `w2` Rails main; `o`, `o2` without our performance PRs; `c`, `c2` without the 50.
To replay with your own commits, change the three SHAs at the top of `arm.sh` and in `table.rb` and `wall_table.rb`.

```sh
script/cpu-census build                                  # the sampling Valgrind, into /opt/c8-valgrind
bash setup.sh APP...                                     # app copies; then db.sh snapshot APP for each
ruby queue.rb 7 alloc-interp:abba alloc-yjit:abba alloc-interp:clean ir-interp:abba ir-yjit:abba ir-interp:clean
ruby table.rb OUT alloc-interp                           # and alloc-yjit, ir-interp, ir-yjit; add c for the clean tree
LANE1="..." LANE2="..." LANE3="..." LANE4="..." bash wall_all.sh 1 16   # afterwards, on a quiet machine
ruby wall_table.rb OUT/wall                              # the claim; wall_checks.rb holds the checks made afterwards
```

`wall-rule.md` is the rule for the time claim. It was written before the first timed comparison.
