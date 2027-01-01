# Five JIT PRs, 1 January 2027

**Leave all five branches.** No replacement landed, and no new failing case on master calls for a patch or a test-only push. Two pending changes matter: 21276 removes the retention seen with RUBY19487 in the probe below; draft 21202 would change three ZS1 test results. Neither is part of master.

## What ran

**All five rebuilt and passed on `70bf1e6a5b400329daf82541f57fa22bb5600ecb`**, the new master after a compacted-hash write barrier fix. Same heads and build settings below. Repeated both YJIT suites, all three `make zjit-test ZJIT_TESTS=-j2` runs, the Ruby tests and threshold-1 JIT btests. Same Ruby counts and skips. All 385 Rust tests passed on both YJIT merges; all 2,301, 2,292 and 2,312 selected ZJIT tests passed respectively, including SIGPROF, with 15 skipped per build. JIT btests passed 2,162 each on YJIT and 2,165 each on ZJIT. In table order the new merged trees are `1adb7ce3a796`, `d97e2adab011`, `580a2c00c63d`, `1094151bf31d` and `3fe61d7b42ec`. No arm64 or full hosted matrix rerun.

### First run and control

Each row is an independent `git merge --no-commit` into `af119e838b2d9e40981b54bdc167015874870df1`, checked against `git merge-tree --write-tree` before building. Linux x86-64, baseruby 4.0.7, rustc 1.101.0, `./configure --enable-yjit=dev --enable-zjit=dev --disable-install-doc optflags=-O1 debugflags=-g0`, `make -j4`. The PRs were open and mergeable. GitHub's 137 successful checks per YJIT head and 138 per ZJIT head finished on December 21 and 25 respectively, on older bases.

| PR | Exact head | Merged tree | Rust passed / run | Ruby tests | btest interpreter / JIT |
|---|---|---|---:|---:|---:|
| [19487](https://github.com/ruby/ruby/pull/19487) | `cf9835206f5054cd72a766874dcd76e29cfa9ba9` | `3ca89726ccc667e1da98cc07742f51b065faedcd` | 385/385 | 176 | 2165/2162 |
| [19492](https://github.com/ruby/ruby/pull/19492) | `f44a5b648f98aa1518d10e8da77bf6e404bb749d` | `105da865a3cce6d597770cec3cb739ca14425f5d` | 385/385 | 173 | 2165/2162 |
| [19659](https://github.com/ruby/ruby/pull/19659) | `14e7ec905b6c436011ec3afc964a6db062723d94` | `96e032e4c79de2479843f6c4e88a3f95d2128e27` | 2300/2301 | 35 | 2165/2165 |
| [19681](https://github.com/ruby/ruby/pull/19681) | `f57a4da53fd2d10fb137f34e0fceadb77aa8081f` | `01d934a4494d726e28eb6be9aa091ef847d4346f` | 2291/2292 | 35 | 2165/2165 |
| [19912](https://github.com/ruby/ruby/pull/19912) | `f794434baed68180077579bb2b932cc2f92919c1` | `55b5fcf4bb7f5f76953ab9a6c8e26a8ccbabac9e` | 2311/2312 | 37 + 775 | 2165/2165 |

YJIT: `cargo test --all-features --manifest-path=yjit/Cargo.toml`, `make test-all TESTS='test/ruby/test_yjit.rb test/ruby/test_yjit_exit_locations.rb'` (one skip each). ZJIT: `make zjit-test` (15 skipped per build), `test_zjit_cli.rb`; for ZS1 also alias, method, refinement, symbol, proc and module at threshold 2. No Ruby suite failures or errors. `make btest BTESTS=-j4` with and without `RUN_OPTS=--yjit-call-threshold=1` or `--zjit-call-threshold=1` passed throughout; the driver reports the 10,000-fiber skip.

**The same SIGPROF test failed on clean master** (2290/2291) and all three ZJIT merges: `test_profile_frames_during_direct_jit_to_jit_entry`, no samples during the loop. It passed alone on all four. RUBY19659 failed twice in parallel; ZS1 also failed filtered while the parallel suite still ran. The test calls a one-argument method with inlining off. No dropped block arguments or Symbol sends in the reproducer.

## [RUBY19487](../pr-queue/items/RUBY19487.md): leave the method-only scope

Since `7bc5bc38c7`, YJIT changed C splat arity, indexed assignment, dead-block marking, branch handling and tests, neither `gen_invokesuper_specialized` nor `gen_send_dynamic`. [21253](https://github.com/ruby/ruby/pull/21253) handles `...` and still rejects singleton receivers. The Class/Module exception follows ordinary sends. The running method guard and both lookup dependencies stay. The tests cover subclasses, a module function with prepend, a rebound block and the ordinary singleton fallback. Warming an inherited class method, redefining its parent and prepending a wrapper gave 11, 27 and 57, still 57 after compaction, on master and the merge.

k0kubun approved `e665844761`, before the method-only restriction. Thomas explained that restriction. `39d1f76b` already added a runtime `is_a?` check on master in December, so the old rebound-block bug alone no longer proves the restriction necessary. Keep the narrower scope rather than extend retention to blocks. The body's block fallback refers to singleton receivers: ordinary blocks can compile.

**Retention is real.** With `--yjit-call-threshold=1`, this printed 0 on master, 200 with the PR and 0 with the PR plus [21276](https://github.com/ruby/ruby/pull/21276) (`3bd538e177`, weak method-entry keys). Each `eval` creates a distinct ISEQ. The pending fix complements the specialization. Prefer that fix first if ordering is a choice.

```ruby
class OtherBase; def self.val = 1; end
200.times { eval('Class.new(OtherBase) { def self.val = super + 10 }.method(:val).call') }
4.times { GC.start }
p OtherBase.subclasses.size
```

The live body matches the item including all six timing rows and ranges. **No independent run found here for that table or the flat invalidation/code-GC assertion.** The [November ledger](../../../docs/upstream/contributions.md) reproduced railsbench 77,273 → 25,961; lobsters 46,208 rather than 43,256 → 4,277 and shipit 33,835 → 5,114 failed the stable-window criterion. Treat the table and counters as historical, not current-master evidence.

## [RUBY19492](../pr-queue/items/RUBY19492.md): leave the approved head

No outstanding request or competing counter fix. The increment follows PC/SP preparation and precedes the call; no stack edits. It emits nothing with stats off. Counter tracing itself enables stats. The existing normal, raise, throw and break tests exercise both outcomes. I also used `def TARGET.call = yield` on a singleton and `def work = TARGET.call { return 37 }`. After 100 warmups, reset stats and call ten times at threshold 30: result 37 and ten singleton fallbacks on both builds; dynamic count 0 on master, 10 on the merge, also 10 with counter tracing. A fifth permanent case would test the same bypass.

The body matches the item. Both pairs of [Sequel runs](../ruby19492/stats-2026-12-16) have exactly 1,000 extra sends per measured iteration, 25,002 → 26,002 except one 25,003 → 26,003 in each pair. `num_send` spans 266,042–266,060 and `send_singleton_class` stays 11,000. The benchmark makes 1,000 `Post[i]` lookups and Sequel 5.94.0 returns from `primary_key_lookup` inside `fetch_rows`. The aggregate logs do not identify the call site independently.

## [RUBY19659](../pr-queue/items/RUBY19659.md): leave the planner rewrite

The changes-requested review is on `c65c6f4c49`. Both requests are met: all three HIR paths use `plan_block_iseq_direct_args` and `emit_send_direct_args`. Codegen gets only the lead arguments. The call snapshot replaces the original argument suffix, preserving the lower stack; `exit_state` retains the entire yield for replay. No ad hoc `argc` adjustment. The simple-ISEQ, auto-splat, too-few and throw checks remain; lambda Proc handlers bypass this path. The two `Kernel#then` tests now reuse a literal block site to avoid testing an ISEQ guard miss instead of forwarding.

Since `ff05ee2418`, `b567909c` guards an attr writer, not yield. [20838](https://github.com/ruby/ruby/pull/20838) conflicts in HIR and snapshots but refactors returning-block sends, not arity. If it lands, preserve both states in its inline tuple. [21090](https://github.com/ruby/ruby/pull/21090) addresses VM argument coercion. Master still requires exact counts. The VM and YJIT drop surplus values. All four [probe sets](../ruby19659) (`probes`, `probes-astra`, `probes-fable`, `throw-probe`) matched interpreter stdout at thresholds 1, 2 and 2 without inlining, including coercion, effects, guard misses, side exits and nonlocal control flow. The added execution and HIR tests cover the boundary. The body matches the item and [historical record](../../../docs/upstream/explainers.md): 25.2 → 4.6 ns, control 4.6 both, no measurable change across 16 benchmarks. No new measurement.

## [RUBY19681](../pr-queue/items/RUBY19681.md): leave the flat index

No `lir.rs` change since `ff05ee2418`. [21205](https://github.com/ruby/ruby/pull/21205) conflicts in this function; it splits GP and FP saves but still scans all intervals. [20993](https://github.com/ruby/ruby/pull/20993) changes register preferences and merges cleanly. Neither solves Shopify 1065. The flat slices meet the no-per-call-intermediate-Vec request. Ordered disjoint ranges let the cursor advance; the two lower bounds match half-open `covers`. The output is excluded from liveness, stack-map registers are unioned once, and sorting after additions restores VReg order for the spill indices. The added two-call push test and existing spill, hole, register and stack-map tests cover this. A branch probe with repeated references, compaction and a raised exception matched the interpreter in the same three ZJIT modes.

The live body matches the item and [December 30 run](../ruby19681/rerun-2026-12-30/README.md) on this head. Lobsters median LIR 2,328,217,662 → 2,199,634,371 ns; paired change −4.6% [−7.4, −2.8], distinct from dividing medians. Other LIR and all total compile times inconclusive (railsbench total A/A fails). The 2,000-call method rounds 471.8 → 76.9 ms to 472 → 77 without extra stats. No runtime claim. This answers the real-workload request. Respect the December 3 communication request; no follow-up text.

## [ZS1](../pr-queue/items/ZS1.md): leave the current tests until the VM changes

`ff05ee2418` already includes the separate live-entry fix [20782](https://github.com/ruby/ruby/pull/20782) (`0750d3c2`). The remaining `vm_method.c` delta invalidates reuse of a basic entry even at unchanged visibility. Master's later single-Ractor cache pruning, forwarded splat fix and attr-writer guard do not replace that. The requested `GetEP 0` → `GetCref`, `assume_expected_cfunc`, `RootBoxOnly` seeded from box enablement and refined/unrefined `define_method` cases are present. The basic check decides eligibility; method machinery protects generated code. Guard exits keep the original block argument; direct frames strip it. C calls with a block cannot be elided. Refined exits mark the sending ISEQ under the VM lock. The open review predates the separate fix landing. [20838](https://github.com/ruby/ruby/pull/20838) also conflicts with this HIR and snapshots, without implementing Symbol sends.

The [round 2, 5 and 15 probes](../zs1) matched the interpreter in all three modes, including Proc identity, redefinition, late `using`, two Ractors and an inlined refined caller. With `RUBY_BOX=1`, k0kubun's example returned `[10]` interpreted, at default ZJIT and thresholds 1 and 2. Creating a box before enabling gave `[11]` there and `[1]` outside. GDB reports 152 bytes for `IseqPayload` with and without the change on x86-64. The old padding explanation predates moving `self_is_heap_object`; no arm64 check.

**Draft [21202](https://github.com/ruby/ruby/pull/21202) (`c9f423c73f`) merges cleanly but changes semantics.** On the combined build 19/22 `symbol_block_arg` tests passed. Replayed all three differences with and without ZJIT: a refined `Symbol#to_proc` gives `[13, [13]]` instead of `[4, [4]]`; after same-definition replacement the three refined calls still give 6 instead of `NoMethodError`, and the evicted Proc identity comparison becomes false instead of true. Master and ZS1 alone agree on all old values. If that draft lands first, revisit these expectations and whether `BOP_TO_PROC` can replace the same-definition cache work. Do not preemptively change them.

The live body is more current than the queue paragraph on inlining, box enablement and cache invalidation. Rafael Mendonça França authored `6170e8d7`; 18180 handled Procs and `bac34035c7` covers forwarded parameters. Both benchmark descriptions fit the fixtures. All five rows, version strings, ratios and 25-iteration stats including 9,472,315 → 9,485,662 bytes match the [November 25 record](../../../docs/upstream/zjit-symbol-block.md), `a43519979c` vs `7b03404bd7`, not this head. No duplicate benchmark run.
