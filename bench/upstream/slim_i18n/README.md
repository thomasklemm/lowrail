# slim-i18n's ideas, measured against i18n

Scripts and patches behind [docs/upstream/slim-i18n-ideas.md](../../../docs/upstream/slim-i18n-ideas.md). The raw runs are in
lowrail-data, listed in [data.tsv](../../../data.tsv).

Pins: Ruby 4.1.0 (`149c31e378`), i18n `a0a416e570`, slim-i18n `9621a83db0`, Rails `e0ab9a5c59`. slim-i18n is third-party
code: run it and the patched trees with an empty environment, as the shell scripts here do.

* `setup.rb`: the five calls of slim-i18n's README, with its translations. `readme_body.rb` passes them to
  `script/upstream-bench`, `objects.rb` prints objects per call, `where.rb` lists allocation sites, calls and CPU frames.
* `probe.sh OUT BASE TREE...`: the differential probe (`probe.rb`), 643,157 observations per tree. `slim_diff.rb` sorts
  the differences of slim-i18n by kind; its probe needs `SKIP_TEXTS=utf16`.
* `probe_texts.sh OUT BASE TREE...`: 60,000 generated texts and values per `SEED`, for prototype `p3`.
* `mutants.sh P1 P2 BASE.txt P3 TEXTS_BASE.txt`: plausible wrong versions of the prototypes against i18n's suite and the probes.
* `full_cache_body.rb`: what an interpolated text costs once `p3`'s cache is full.
* `request_ir.sh`: objects and Callgrind instructions of three blog requests per i18n commit. `census_share.rb`: i18n's part
  of request CPU in the November gem census.
* `store_cost.rb`: loading, the first translation and the translation after a store. `shipped_modules.rb`: what i18n's own
  `Memoize` and `InterpolationCompiler` give.
* `patches/`: the prototypes `p1`, `p2` and `p3`, and one ablation per idea, all against i18n `a0a416e570`. The ablations are for
  measurement only and change behaviour. They and `p3` follow slim-i18n by Sampo Kuokkanen, and `ablation-g.diff` and
  `ablation-all.diff` contain code copied from it (MIT, [licence](patches/LICENSE-slim-i18n.txt)).

```sh
git -C I18N_CLONE worktree add --detach ../p1 a0a416e570 && git -C ../p1 apply patches/p1-default-pattern.diff
bash probe.sh OUT ../base ../p1 ../p2
script/upstream-bench --out OUT --base ../base --candidate ../p1 --gems "" --ruby 4.1.0 --valgrind PREFIX \
  --modes interp,yjit -n 1000 bench/upstream/slim_i18n/readme_body.rb
```
