# Protected calls with an explicit receiver in CRuby (2026-12-01)

Can every `protected` call with an explicit receiver (`other.secret`) get cheaper in CRuby, in the interpreter and in ZJIT, so Rails and gems need no per-site changes like [OO1](../../bench/upstream/pr-queue/items/OO1.md)? Research only: nothing was opened, posted or commented on upstream.

**Result.**

* **The hypothesis holds.** On Ruby master a protected send costs 233–293 Ir more than a public one without a JIT. The protected check (`rb_obj_is_kind_of`) is about 44 of that. The rest is the missed call-cache fast path: `vm_call_method` runs every protected call on a stack copy of the call cache, so the fast path set up for it is thrown away, and `vm_call_cacheable()` refuses the argument-setup fast paths for protected methods anyway.
* **Census:** 105,355 protected sends with an explicit receiver in 64 workloads of census 14's 7 apps on Rails main (plus CodeTriage on 4.0.10), 0 denied. Mean per request: CASA 398, Writebook 285, Hackatime 194, CodeTriage 134, PingCRM 78, Redprints 61, Blog 50, react-starter-kit 43. `OrderedOptions#_get` (OO1's site) is 48% of them, `WhereClause#predicates` 24%. Every call site and receiver class saw exactly one caller class.
* **Interpreter fix, PCC1** (held queue item, [`a3a8cd32b5`](https://github.com/thomasklemm/ruby/commit/a3a8cd32b5625c5a4bdf867e6dd222ef95adfb0a) on our fork, about 100 lines): a protected method's call cache keeps its fast path and remembers the class of the last caller `self` that passed. Per call without a JIT: OO1's `_get` 499 → 327 Ir, iseq method 457 → 228, `attr_reader` 378 → 174, `attr_writer` 490 → 243; master ZJIT's protected fallback falls by about 40% too. Only input slower than master: a protected zsuper, +3%. Approved by thermos-opus and opus after three rounds (they found a GC slot-reuse bug, a Ruby::Box exactness gap and an `attr_writer` slowdown, all fixed).
* **Whole requests barely move.** PCC1's whole-request Callgrind is −0.26% to +0.21% without a JIT and −0.10% to −0.32% under master ZJIT on five apps (Blog −1.73%, Hackatime −1.78%, where PCC1's own A/A is 1.1% and 2.9%); master's A/A is ≤ 0.30%. YJIT unchanged. In wall time (benchmark-driver, A/A within ±4%) PCC1 makes protected calls 27–39% faster without a JIT and 29–46% under ZJIT.
* **New correctness lead:** `zjit-headline9` raises `TypeError` (no implicit conversion of Array into Hash) at CASA's casa_case.rb:206 under ZJIT, 10 times, where master ZJIT raises it 0 times. Not minimized; nothing filed.
* **ZJIT:** k0kubun's `zjit-headline9` compiles protected sends at the cost of public ones (our closed ruby/ruby#19483 as `4cd6ebded9`, plus his `6b111be2d6`); ruby/ruby master still falls back on all of them, and Shopify/ruby#1109 is open and unassigned. What remains after headline9 is protected `ALIAS`/`REFINED` entries, sends ZJIT leaves dynamic for other reasons, and every Ruby without a JIT: the interpreter path PCC1 covers.
* **ruby-bench** ([ruby-bench/](../../bench/upstream/protected-calls/ruby-bench/README.md)): no wall-time effect on railsbench, lobsters, shipit, rubocop or the liquid benchmarks in any mode (gated cells inside A/A, about ±3% resolution). Callgrind Ir per iteration falls 0.10–0.27% without a JIT and 0.19–0.28% under ZJIT where protected sends are dense, outside the Ir A/A; YJIT unchanged.
* **Recommendation:** keep PCC1 held. It is exact and large per call, but no app request moves outside A/A without a JIT, and a new VM mechanism needs a ruby-bench effect. Thomas decides whether to pursue it (next step: railsbench and lobsters with A/A). On the ZJIT side nothing is to build: the fix sits in k0kubun's headline branches. OO1 stays as it is.

## Pins and method

* Ruby master [`fb69fe293b`](https://github.com/ruby/ruby/commit/fb69fe293b0aeba0dc8f86a5b2ceb153ac4e5173) (2026-12-01), release builds with YJIT and ZJIT (`optflags=-O3`, [build.sh](../../bench/upstream/protected-calls/interp/build.sh)): `master`; with the first prototype ([proto.patch](../../bench/upstream/protected-calls/interp/proto.patch)): `proto`; with PCC1 ([proto2.patch](../../bench/upstream/protected-calls/interp/proto2.patch), head `a3a8cd32b5`): `proto2`; k0kubun/ruby `zjit-headline9` [`e87bbd8780`](https://github.com/k0kubun/ruby/commit/e87bbd8780eef4ab50e5ffa0ccecfbce3b2c03de) (2026-11-30): `h9`.
* Per-call Callgrind ([interp/](../../bench/upstream/protected-calls/interp/README.md)) on a 2-core orb, repeated on the a1.xxlarge census orb (Intel Xeon @ 2.60GHz); census, whole-request Callgrind and benchmark-driver on that a1.xxlarge ([protected-calls/](../../bench/upstream/protected-calls/README.md)).
* Rails main `439aad5ac9` and census 14's ZJIT corpus (`censusz14`, frontier-master overlays), as in [zjit-census-14](zjit-census-14.md). Census counts: `RubyVM.protected_sends` from [count.patch](../../bench/upstream/protected-calls/interp/count.patch), interpreter, 10 counted requests after 20 warm-up per workload.

## 1. Protected sends per request

| App | Workloads | Mean sends per request | Range |
| --- | ---: | ---: | --- |
| CASA | 10 | 397.9 | 14–831 |
| Writebook | 8 | 285.4 | 6–517 |
| Hackatime | 12 | 193.5 | 69–359 |
| CodeTriage (4.0.10) | 7 | 134.3 | 46–294 |
| PingCRM | 8 | 77.8 | 39–111 |
| redprints-cfp | 8 | 61.1 | 2–104 |
| Blog | 10 | 49.5 | 7–126 |
| react-starter-kit | 8 | 43.1 | 2–63 |

Top sites (calls per request summed over workloads / mean per workload reaching it / max; apps reached):

| Site (Rails main 439aad5ac9) | Callee | Method kind | Component | Calls per request | Apps |
| --- | --- | --- | --- | --- | ---: |
| ordered_options.rb:108 | `OrderedOptions#_get` | cfunc alias | Active Support | 5,075 / 83 / 430 | 7 |
| where_clause.rb:22 | `WhereClause#predicates` | attr_reader | Active Record | 1,275 / 25 / 175 | 7 |
| where_clause.rb:32 | `WhereClause#predicates` | attr_reader | Active Record | 812 / 16 / 110 | 7 |
| journey/visitors.rb:46 | `Format#add_to` | iseq | Action Pack | 584 / 15 / 101 | 7 |
| routing_url_for.rb:140 | `UrlFor#optimize_routes_generation?` | iseq | Action View | 463 / 16 / 99 | 6 |
| where_clause.rb:18 | `WhereClause#predicates` | attr_reader | Active Record | 400 / 11 / 59 | 5 |
| uri/generic.rb:1167 | `URI::Generic#set_path` | iseq | uri gem | 252 / 36 / 36 | 1 |
| predicate_builder.rb:139 | `PredicateBuilder#table=` | attr_writer | Active Record | 211 / 11 / 79 | 5 |
| rubygems/version.rb:369, :370 | `Gem::Version#sort_key` | attr_reader | rubygems | 71 / 1.7 / 7 each | 5 |
| strong_parameters.rb:1248 | `Parameters#permitted=` | attr_writer | Action Pack | 34 / 1.6 / 3 | 7 |
| sentry-ruby scope.rb:136–149 | 14 `Scope#…=` | attr_writer | sentry-ruby | 66 / 5.5 / 10 each | 1 |

By callee: `_get` 48.2%, `predicates` 23.7%, `add_to` 5.5%, `optimize_routes_generation?` 4.4%, `set_path` 2.4%, `table=` 2.0%. By method kind: cfunc 48.6%, attr_reader 25.7%, iseq 14.6%, attr_writer 11.2%. 0 denied sends. Every (site, receiver class) pair had one caller class; replaying the prototype's guard over the trace missed 2 of 105,355 sends (first touches).

**Ir share.** The whole-request Callgrind below is the measured answer: removing about three quarters of the interpreter's protected overhead moved no app outside A/A, so protected sends are at most a few tenths of a percent of a request without a JIT. Under YJIT the overhead is 33–49 Ir per send (its own guard), under 0.02% of a request. Under master ZJIT the overhead per send is 400–540 Ir; PCC1's ZJIT deltas (−0.1% to −0.4%, Blog −1.0%) remove a bit over half of it, so the share is about 0.2–0.8% (Blog up to about 2%, with a 1–3% A/A). OO1's −1.2% per Blog/Writebook request under master ZJIT (bench/upstream/oo1/README.md) is the same order.

## 2. Interpreter

### Where the cost is

`vm_call_method` (vm_insnhelper.c, master) on a protected method without FCALL checks `rb_obj_is_kind_of(cfp->self, defined_class)`, then copies the call cache onto the stack and runs `vm_call_method_each_type` on the copy. The check depends on the caller's `self`; the call cache is keyed by the receiver's class and shared by every caller. So `call_` stays `vm_call_general`, and each protected call redoes dispatch. `vm_call_cacheable()` (vm_insnhelper.h, since John Hawthorn's 9312f4bf62 of 2022, which allowed caching only for protected FCALLs) refuses iseq fast paths for them, and `vm_cc_attr_index_set()` won't keep an ivar index in an unmarkable copy.

Ir per call above an empty loop, master, no JIT ([micro.rb](../../bench/upstream/protected-calls/interp/micro.rb), [ir.txt](../../bench/upstream/protected-calls/interp/ir.txt), [attribution.txt](../../bench/upstream/protected-calls/interp/attribution.txt)):

| method kind | public | protected | protected − public | of which `rb_obj_is_kind_of` |
| --- | ---: | ---: | ---: | ---: |
| alias of `Hash#[]` in a Hash subclass (OO1's `_get`) | 282 | 515 | 233 | 44 |
| iseq method | 184 | 478 | 293 | 44 |
| `attr_reader` | 128 | 398 | 270 | 44 |

The rest is `vm_call_method` and `vm_call_method_each_type` again, `CALLER_SETUP_ARG`, the generic cfunc or iseq setup, and for `attr_reader` the shape lookup. The missed fast path is about 80% of the overhead, the class check 15–20%.

### PCC1

Described out loud ([proto2.patch](../../bench/upstream/protected-calls/interp/proto2.patch)):

* Normal call caches of protected methods, outside Ruby::Box, get a layout with two more fields: `call`, the kept fast path, and `caller_klass`, a weak reference to the class of the last caller `self` that passed.
* The first allowed call runs `vm_call_method_each_type` on a stack copy flagged as passed, so it may set up the same fast path and ivar index a public call would (`vm_call_cacheable()`, `vm_cc_attr_index_set()` and the `ATTRSET` branch accept the flag). Afterwards the handler, `aux_` and IVAR/BF flags go into the shared cache, and `call_` becomes `vm_call_protected` with a release store.
* `vm_call_protected` loads `call_` with acquire; if the caller's class differs from `caller_klass`, it runs only the kind_of check, denies through `vm_call_method_missing_body(…, MISSING_PROTECTED)` or remembers the class with `RB_OBJ_WRITE`; then it runs the kept handler on a stack copy and writes back what the handler changed.
* A denied call no longer writes `method_missing_reason` into the shared cache.

Ir per call, method called once per send from a loop ([micro2.rb](../../bench/upstream/protected-calls/interp/micro2.rb), [a3a8cd32b5.tsv](../../bench/upstream/protected-calls/interp/a3a8cd32b5.tsv); master twice as A/A, pairs within 10 Ir):

| shape | public | protected, master (A/A) | protected, PCC1 |
| --- | ---: | ---: | ---: |
| `Hash#[]` alias, no JIT | 263 | 499 / 497 | 327 |
| iseq method, no JIT | 166 | 457 / 460 | 228 |
| `attr_reader`, no JIT | 109 | 378 / 379 | 174 |
| `attr_writer`, no JIT | 177 | 490 / 493 | 243 |
| two caller classes alternating, no JIT | 578 | 814 / 816 | 728 |
| three caller classes rotating, no JIT | 557 | 793 / 789 | 711 |
| `Hash#[]` alias / iseq / `attr_reader` / `attr_writer`, master ZJIT | 169 / 30 / 33 / 35 | 561 / 573 / 449 / 531 | 389 / 342 / 242 / 282 |
| three caller classes rotating, master ZJIT | 260 | 651 / 648 | 572 |

YJIT doesn't reach this path (its own guard); its cells move by at most 5 Ir. The slowest input, from thermos-opus: a protected zsuper (`protected :m` in a subclass of a public method) keeps nothing and costs 678 → 698 Ir (+2.9%), ZJIT 789 → 811 (+2.6%). A first version that kept one caller class without the kind_of-only miss path was 7–10% slower than master for rotating callers ([alt.tsv](../../bench/upstream/protected-calls/interp/alt.tsv)); the census shows no app has more than one caller class per site and receiver class.

### Whole requests

Steady Ir per request, census 14z's Callgrind lanes, first prototype (`proto`) against master, A/A in parentheses (master; proto), excluding glibc allocator internals where they moved the A/A:

| App | no JIT | master ZJIT | YJIT (control) |
| --- | --- | --- | --- |
| Blog | −0.15% (2.4; 2.1) | −1.03% (1.0; 3.3) | +0.22% |
| CASA | +0.04% (0.00; 0.02) | −0.11% (0.01; 0.05) | −0.00% |
| Hackatime | +0.24% (0.08; 0.05) | −0.09% (0.15; 0.10) | −0.27% |
| PingCRM | −0.02% (0.01; 0.05) | −0.21% (0.02; 0.24) | −0.10% |
| react-starter-kit | +0.11% (4.2; 0.24) | −0.11% (0.66; 0.62) | +0.40% |
| redprints-cfp | +0.02% (0.39; 0.07) | −0.19% (1.2; 0.91) | −0.46% |
| Writebook | −0.03% (0.01; 0.01) | −0.38% (0.04; 0.03) | +0.04% |

Hackatime's +0.24% is code layout (`vm_exec_core` grew by 880 bytes in that build; 80 in PCC1's). No cell reaches 1% outside its A/A, so no wall cohort ran. PCC1 (`a3a8cd32b5`) against master, same lanes, without glibc allocator internals, A/A (master; PCC1) in parentheses ([request/](../../bench/upstream/protected-calls/request/README.md)):

| App | no JIT | master ZJIT |
| --- | --- | --- |
| Blog | −0.20% (0.78; 0.31) | −1.73% (0.30; 1.10) |
| CASA | −0.12% (0.00; 0.02) | −0.15% (0.26; 0.23) |
| Hackatime | +0.21% (0.04; 0.61) | −1.78% (0.16; 2.93) |
| PingCRM | −0.13% (0.25; 0.01) | −0.10% (0.00; 0.07) |
| react-starter-kit | +0.15% (0.29; 0.14) | −0.18% (0.23; 0.14) |
| redprints-cfp | −0.09% (0.00; 0.17) | −0.32% (0.18; 0.06) |
| Writebook | −0.26% (0.01; 0.02) | −0.24% (0.03; 0.17) |

Hackatime's ZJIT twins for PCC1 are retries after Valgrind 3.19 crashed in its decoder; their A/A is wide. Raw PingCRM without the allocator exclusion is +0.81% (malloc_consolidate, unlink_chunk).

**Wall time** (benchmark-driver, [vm_call_protected.yml](../../bench/upstream/protected-calls/vm_call_protected.yml), a1.xxlarge, CPU 2 pinned, `--repeat-count 10`, master-vs-master A/A within ±4%; [percall/](../../bench/upstream/protected-calls/percall/README.md)): PCC1 against master, protected iseq / `attr_reader` / cfunc alias +34% / +39% / +27% i/s without a JIT and +46% / +39% / +29% under ZJIT; two alternating callers +8.4% / +13.4%; public controls −4.3% to +7.6%. The first prototype made the public controls 7–19% slower in wall time with no Ir change, most likely code layout (its `vm_exec_core` grew by 880 bytes, PCC1's by 80); PCC1 doesn't show it.

### Memory and exactness

* **Memory:** call caches of protected methods move from the 40-byte to the 64-byte heap slot (ObjectSpace dump). Call caches exist per receiver class, method and argument shape, not per call site. FCALL caches of protected methods also take the larger layout without using it.
* **Receiver side** (redefinition, visibility change, `include`/`prepend` into the receiver's ancestry, `using`): unchanged; they invalidate the call cache or its method entry, and the kept fields go with it. Visibility flips run under the VM barrier together with invalidation (ruby/ruby#19986).
* **Caller side:** only a passing class is kept, keyed by `rb_class_of(self)`, so singleton classes and special constants are their own keys. A class's ancestors only grow, so a class that passed keeps passing. **Ruby::Box** breaks that (ancestors differ per box), so nothing is kept when Box is available.
* **Refinements:** the check uses the refined class as before; refinement call caches don't get the layout; `VM_METHOD_TYPE_REFINED` resolves per call. **BasicObject** callers via `instance_exec` key on their own class; `send` and FCALL skip the check as before; `module_function` copies are private.
* **GC:** `caller_klass` is weak, cleared when the class dies and updated by compaction; the store has a write barrier (`RB_OBJ_WRITE`). Without it, a minor GC freed a young caller class still named by an old cache, and an unrelated class reusing its slot passed the check (opus's repro, [gc_reuse.rb](../../bench/upstream/protected-calls/interp/gc_reuse.rb); fixed and confirmed with a negative control).
* **Ractors:** the kept handler and `aux_` are written before `call_` is published with a release store, and read after an acquire load, the pattern of `vm_call_single_noarg_leaf_builtin`.
* **Accepted difference:** with a core leaf builtin made protected (`class Integer; protected :zero?; end`), a `:call` TracePoint enabled later fires on fewer calls, as master already does for public leaf builtins (DECISIONS: core redefinition).

Probes, identical to master in the interpreter, `--yjit` and `--zjit`: ours ([probe.rb](../../bench/upstream/protected-calls/interp/probe.rb), 379 results), thermos-opus's probe2/probe3 (444 + 75), opus's diff.rb (1,549 cases), [box.rb](../../bench/upstream/protected-calls/interp/review-probes/box.rb), gc_reuse3 (0 of 100,000 unrelated callers passed), Ractor tests. Tests on PCC1: targeted test-all including test_box and test_settracefunc 1,416 tests 0 failures; full test-all, test-all under YJIT and ZJIT, btest (all three modes), test-spec (both modes) with the same environmental failures as master (`test_handle_interrupt_masks_sigint`, two `CLOCK_*_ALARM` spec errors); the commit's new test fails when the caller-class guard is removed.

## 3. ZJIT

**Master.** `zjit/src/hir.rs` leaves every protected send without FCALL dynamic (`SendNotOptimizedNeedPermission`). The dynamic send runs the interpreter's protected path plus the fallback, so it costs more than the interpreter: protected iseq 573 Ir against 30 public. Census 14's ZJIT pass: `send_fallback_send_not_optimized_need_permission` 1,310 per op summed over 7 apps ([reasons.tsv](../../bench/upstream/census14z/data/reasons.tsv)).

**k0kubun's headline branches.** `zjit-headline8` (`58ce40c2ca`) carries `1ddd4e91a8` "ZJIT: Guard protected sends with the runtime caller self" (our closed ruby/ruby#19483); `zjit-headline9` (`e87bbd8780`, 99 commits on master) carries it as `4cd6ebded9` plus `6b111be2d6` "ZJIT: Guard protected sends in inlined frames with the frame's self". The guard is `IsA(self, defined_class)`, which folds when the type of `self` is known. Neither is on master, no ruby/ruby PR carries them, and Shopify/ruby#1109 is open, unassigned, no comments (2026-12-01). On h9 protected sends cost what public ones do (iseq 24 vs 1, `attr_reader` 28 vs 26, `_get` 158 vs 155; rotating callers no extra). h9 is 8–17% fewer Ir per request than master ZJIT on six apps (all its changes, not only this one); its CASA cells failed with an HTTP 500: under h9 ZJIT `PATCH casa case` raises `TypeError: no implicit conversion of Array into Hash` at app/models/casa_case.rb:206 (`update!(args)` inside `transaction`, `CasaCase#update_cleaning_contact_types`) 10 times, master ZJIT 0 times ([h9-casa-debug.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/request/h9-casa-debug.tar.xz)). That is an interpreter/JIT divergence on k0kubun's branch, unrelated to protected sends. Bisected to `c95320d3fa` "ZJIT: Specialize zsuper from methods with keyword parameters" (k0kubun, 2026-11-21; not on master): a zsuper from a method with keyword parameters into a `(...)` method passes the keywords as explicit values while the forwarded callinfo still says kw-splat, so the callee raises TypeError. Our guard `4cd6ebded9` and `6b111be2d6` are not involved. Five-line repro and record: [h9-casa-typeerror](../../bench/upstream/protected-calls/h9-casa-typeerror/README.md). Nothing filed.

**What remains after headline9:** protected entries of type `VM_METHOD_TYPE_ALIAS` (an `alias` of an included module's method) and `REFINED` stay dynamic; sends ZJIT leaves dynamic for other reasons (polymorphic, megamorphic, splats, block arguments) take the interpreter path; and every Ruby without a JIT. PCC1 covers all three. The two changes don't overlap and would be two ruby/ruby PRs (one concern per PR).

**YJIT**, only to learn from: `jit_protected_callee_ancestry_guard` calls `rb_obj_is_kind_of` on every protected send (33–49 Ir over public) and never folds it. Inside a method the class of `self` is fixed per call, which is what both the ZJIT guard and PCC1 use.

## Recommendation

* **PCC1: held, parked unless Thomas wants it.** It is exact (two approving reviews on `a3a8cd32b5`, large probes, full suites), L2, and halves the interpreter's cost per protected call, but whole requests stay inside A/A without a JIT and ruby/ruby needs a ruby-bench effect for a new VM mechanism. ruby-bench (railsbench, lobsters and four more, with A/A) shows no wall-time effect and 0.1–0.3% fewer Ir; if Thomas still wants it, he names the item.
* **ZJIT:** nothing to build; the guard is in k0kubun's headline branches. If it hasn't reached master before 4.1, that is the item to ask about, not a new PR.
* **Rails:** no new per-site changes. OO1 keeps its own per-call case on 4.0.x.
* **h9 CASA divergence:** minimized and bisected (above); a note to k0kubun needs Thomas.

## Data

* [bench/upstream/protected-calls/interp/](../../bench/upstream/protected-calls/interp/README.md): micros, Callgrind totals and dumps, attribution, probes (ours and the reviewers'), GC and Ractor repros, patches, per-head TSVs.
* [bench/upstream/protected-calls/](../../bench/upstream/protected-calls/README.md): `census/` (counts per workload and site, raw), `request/` (whole-request Callgrind), `percall/` (jit2 with h9, benchmark-driver), `tests/`.
* Queue item [PCC1](../../bench/upstream/pr-queue/items/PCC1.md).
