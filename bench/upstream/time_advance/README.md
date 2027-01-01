# `Time#advance` by whole days for UTC times (TAD1)

Queue item: [TAD1](../pr-queue/items/TAD1.md). Report: [YJIT round](../../../docs/upstream/yjit-rails-round.md). Patch: [`advance.patch`](advance.patch)
on Rails `ec92f1ca33`; the branch exists only locally, so build it from the patch.

* `probe.rb BASE_TREE BRANCH_TREE [RANDOM_CASES]`: both versions in one process, comparing class, exact value, zone and errors. `BD=3.3.1` selects an older
  bigdecimal. `TZ=:DIR/Etc/UTC`, with zone data from `zic -L leapseconds`, adds leap seconds.
* `body.rb`: the cases for `script/upstream-bench`, run with `--gems activesupport` on Ruby 4.1.0 and 4.0.10.
* `main.rb`, `branch.rb`: the two methods, loaded after boot by the request measurements. `branch.rb` is the code of the patch.
* `request_ir.sh OUT LABEL WORKLOAD [WARMUP] [CALLS]`, then `ir_table.rb OUT`: instructions of a whole request.
* Request timing: `../runtime_classes/time_ab.rb OUT.json APP yjit main.rb -- branch.rb`, 160 rounds under YJIT and 80 in the interpreter.
