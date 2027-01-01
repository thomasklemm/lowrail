# One Hash singleton class per request under ZJIT (ZSC1)

**A small ZJIT change closes about 91% of the gap that deleting http_accept_language's middleware closes in
Mastodon** (56.2 → 41.2 ms mean server time against 39.7 ms with the middleware deleted, four rounds), and an app can
take the whole gap today with one line. **But that patch is no longer the proposal, and the work is
[paused](#paused-on-2027-01-01-state-on-master-94247e33fe):** the ZJIT team has turned down one of its three steps, and another
can side-exit on every call. Nothing has gone upstream.

TD1 found that the middleware's per-request `def env.http_accept_language` makes ZJIT side-exit about 28,000 times
per Mastodon request. This record explains why the exits never stop, compares fixes, prototypes one on master
`9f677d0cb5` in three steps (a sticky seen-set, a class-pointer guard, one extra version), checks it for correctness
and regressions as far as the tests below reach, measures the app-side line in Mastodon and Loomio, and traces which
singleton classes four apps create per request. The risk of the guard that the Prototype section leaves open is settled in the next section.

## Paused on 2027-01-01: state on master `94247e33fe`

**Thomas paused Ruby and ZJIT work at 22:45 UTC until the ZJIT team merges our open PRs, and wants nothing posted there.**
No final patch exists, and no design is chosen. This section supersedes the older ones where they differ.

**No fix by the ZJIT team was found** in public PRs, issues and Shopify/ruby branches since 2026-12-26 (checked 2027-01-01).
Shopify/ruby#1120 is still open and unassigned. The only related merge is ruby/ruby#21197, which makes specialized
`attr_writer` sends respect the singleton-class assumption.

**The sticky seen-set (step 1) should not be proposed again.** ruby/ruby#19658 contained the same set. XrXr answered that
they "likely won't go with any of this patch -- at least for now" and that the aggressive speculation is intentional. The
class guard (step 2) was ruby/ruby#19669, closed by its author without a review. Extra versions after an invalidation at
the limit (step 3) resemble ruby/ruby#19617, which XrXr approved before k0kubun closed it for lack of a case.

### The class guard can fail on every call; that question is settled

Neon pointed out that a receiver whose class is known statically gets the guard whatever its profile says. Confirmed: when
a callee decorates a literal Hash with `extend` or `define_singleton_method`, or a parameter is read, decorated and read
again, the old proposal's guard failed once per call through 1.1M calls, while master took 6 to 11 exits in total
([known_decorated.rb](../../bench/upstream/zsc1/known_decorated.rb)). Neon's own example, with `def h.extra`, does not
show it: every design exits once per call there and no class check runs.

The cost depends on what follows the guard. Short methods showed no clear difference. With a 1,000-iteration loop
after it, the old proposal took 2.9 to 5.2 s against master's 0.47 s
([guard_then_loop.rb](../../bench/upstream/zsc1/guard_then_loop.rb)). **So the guard in `zsc1.patch` is rejected.**
Whether the failing version was the ISEQ's final one was not inspected.

### Two designs without a failing guard remain

[zsc1-designs-94247e33fe.patch](../../bench/upstream/zsc1/zsc1-designs-94247e33fe.patch) is an experiment build that
switches designs with `ZJIT_SC_MODE`, not a proposal. Both candidates took 0.24 s in the loop case, removed the exits
in both older repros and matched the interpreter in nine configurations each.

- **Class branch (mode 76):** an ISEQ invalidated for a singleton class stops assuming for every class. Its sends compare
  the class pointer and take either the specialized path or a dynamic send. One extra version at the limit.
- **Dynamic sends only (mode 36, from Astra's design):** master's speculation stays as it is. An ISEQ whose final version
  a singleton class invalidates gets one more version, which never assumes and sends dynamically. Smaller and no class
  check, but every send on a class that can have singleton classes is dynamic in that version.

Mastodon, same harness and Rails commit as above, all on the experiment binary, mean server time in ms:

| Design | Round a | Round b | Mean |
| --- | ---: | ---: | ---: |
| Mode 0: master's behaviour | 56.32 | 51.20 | 53.76 |
| Mode 8: per-ISEQ back-off, dynamic sends | 49.91 | 42.99 | 46.45 |
| Mode 12: mode 8 + extra version | 50.57 | 45.61 | 48.09 |
| Mode 36: dynamic sends, extra version | 49.40 | 41.99 | 45.70 |
| Mode 76: class branch, extra version | 42.92 | 43.87 | 43.40 |
| Reference: middleware without the singleton method | 46.20 | 35.80 | 41.00 |

**These two rounds cannot rank modes 36 and 76.** Each won one round, and master and the reference moved by 9% and 23%
between rounds. The orb's speed check also ran faster late in round b. Every design beat master in both rounds.

Stats runs (5,500 requests including warmup): master 152.6M exits, 150.9M of them singleton exits, and a 42.2 MB code region;
mode 36 1.78M exits, 638M dynamic sends for a seen singleton class, 44.2 MB; mode 12 1.78M, 742M, 36.0 MB. The mode 76 stats
run was stopped partway, so its file is not comparable.

### Open: master was faster in two small shapes although it exits on every call

In [worst_guard.rb](../../bench/upstream/zsc1/worst_guard.rb), with plain receivers only, master took 0.46 s and 0.67 s in the
`one` and `many` shapes, against 0.81 to 0.88 s and 1.77 to 2.08 s for the variants. These are single runs with
`--zjit-stats`, whose counters may slow compiled code more; that is a guess. The rerun without stats was queued and
never started. Until it is explained, no design here is shown to be free of regressions.

### Not done

- a clean patch of a chosen design. `zsc1.patch` still applies to `94247e33fe` but was not built or tested there
- ZJIT's unit tests and Ruby's test suites on any new design
- comparison with the two separate master builds, which were built but never used for timing
- railsbench, lobsters, shipit, Loomio, warmup, and code size beyond the stats runs above
- reviews by Astra, Opus and Neon, and the comment draft
- more than one call site type in the loop case, and the `mega` shape

A lead read in the source, not tested: `objtostring` in `hir.rs` emits a `NoSingletonClass` patch point for strings,
but the interpreter's `vm_objtostring` returns any string before it looks up a method, so it looks unnecessary.

### Next step when work resumes

1. Check Shopify/ruby#1120 and ZJIT's commits again, then rebase the experiment patch.
2. Run `worst_guard.rb` without stats, interleaved with a second master arm. If master still wins, find out why first.
3. Run at least four more Mastodon rounds of modes 0, 36 and 76. Prefer mode 36 if it stays within the noise, because it is
   smaller and leaves the team's speculation alone.
4. Only then write the clean patch and do the items under Not done. Whether to post anything is Thomas's decision.

Small-repro numbers are in [results-2027-01-01.txt](../../bench/upstream/zsc1/results-2027-01-01.txt), copied from the terminal
because those runs wrote no files. The Mastodon records, stats and scripts are in lowrail-data:
[runs-2027-01-01.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/88f4be4feac29c5e0142ee14d73cc9f18c0f8953/bench/upstream/zsc1/runs-2027-01-01.tar.xz).

## Why the exits persist: re-speculation drives ISEQs to the version limit

`HttpAcceptLanguage::Middleware#call` runs `def env.http_accept_language` on every request, so every request gives
one Rack env `Hash` a singleton class. ZJIT compiles sends to `Hash` behind a `PatchPoint(NoSingletonClass(Hash))`,
and creating that singleton class invalidates every version that holds such a patch point. Two things then keep the
exits going, on Ruby 4.1.0 and on master `9f677d0cb5` alike (the three functions involved are identical):

1. **Re-speculation.** An ISEQ backs off only when both hold: it was itself invalidated for singleton class
   creation (`was_invalidated_for_singleton_class_creation`, per-ISEQ feedback), and `has_singleton_class_of(Hash)`
   is true. Fresh ISEQs always speculate. But `has_singleton_class_of` is true only while the class's patch-point
   set is empty, so as soon as one fresh ISEQ adds a patch point, invalidated ISEQs speculate again, and the next
   request invalidates them again.
2. **The version limit makes the exit permanent.** Each invalidation retires one of an ISEQ's four versions
   (`--zjit-max-versions`). At the limit, `invalidate_iseq_version` refuses to retire the version, but its patch
   points have already been patched into jumps to their side exits, so each traversal of a patched site exits and
   finishes the method in the interpreter. ISEQs that spent their versions on something else (constants, method
   redefinition, recompile exits) reach this state on their first singleton invalidation.

Both parts show up in two small repros on master (measurement build, counters over the whole run; outputs in the
review archive, see Data):

| Run | Exits | Singleton exits | Notes |
| --- | ---: | ---: | --- |
| [respec_repro.rb](../../bench/upstream/zsc1/respec_repro.rb), mode 0 | 436,296 | 416,325 | 243 assumptions emitted by ISEQs already invalidated for a singleton class (`nosc_respeculation_count`), 63 refused invalidations (counted per patch point), 13.1M dynamic sends |
| same, mode 1 (sticky seen-set) | 19,971 | 0 | 0 re-speculations; 14.4M dynamic sends: the set ends the loop when no ISEQ is at the limit yet |
| same, mode 0 with `--zjit-max-versions=8` | 19,971 | 0 | still 324 re-speculations and 149 invalidations: more versions hide the loop here, they don't end it |
| [f1_noreset.rb](../../bench/upstream/zsc1/f1_noreset.rb), mode 0 | 400,415 | 400,000 | 3 refused invalidations; unchanged at modes 1 and 3, because the ISEQ spent its versions on method redefinition before its first singleton invalidation |
| same, mode 7 (one extra version) | 420 | 0 | one extra version; 1.2M guards passed, 0 failed |
| same, mode 0 with `--zjit-max-versions=8` | 420 | 0 | 1.2M dynamic sends instead of guards |

In Mastodon the same mechanism is inferred, not traced per ISEQ: on master, `--zjit-stats` over 3,000 warmup and
2,500 measured requests counts 152.2M exits, 150.46M (98.8%) of them singleton exits, 29.5M `SingletonClassSeen`
dynamic sends and 3,507 invalidations; with the prototype at mode 7, 1.74M exits and 2,214 invalidations.

On Ruby 4.1.0 the same counters, with a code region large enough that no compile failed (`--zjit-exec-mem-size`
1024 at limit 64; 0 out-of-memory compile errors in all four runs):

| Mastodon, Ruby 4.1.0 | Exits | Singleton exits | `SingletonClassSeen` dynamic sends | Invalidations | Code region |
| --- | ---: | ---: | ---: | ---: | ---: |
| limit 4 (default) | 157.0M | 155.2M (98.9%) | 24.6M | 3,518 | 41.9 MB |
| limit 4, middleware deleted | 1.94M | 0.21M | 21.1M | 781 | 34.2 MB |
| limit 64 | 13.7M | 12.4M | 250.1M | 6,546 | 91.6 MB |
| limit 64, middleware deleted | 1.36M | 0 | 20.9M | 1,020 | 74.8 MB |

Sixteen times the versions cut singleton exits by 92% but turn most of them into dynamic sends (24.6M → 250.1M) and
nearly double the invalidations and code: a higher limit changes how the loop costs, it does not end it. The deleted
runs still make about 21M `SingletonClassSeen` dynamic sends, from singleton classes the app creates elsewhere (see
Reach).

**YJIT avoids most of the cost for two reasons** (read from its source), not because its bookkeeping differs: its `has_singleton_class_of`
has the same empty-set test. YJIT uses the no-singleton assumption only to skip a class guard on `Array`, `Hash` and
`String` receivers whose class is already known, and when it declines it emits that class-pointer guard instead
(`jit_guard_known_klass`), so only receivers that really have a singleton class leave the fast path. And YJIT has no
per-ISEQ version cap for invalidated blocks: an invalidated block is regenerated on its next call, so an invalidation
costs a recompile, not a permanent exit. ZJIT instead falls back to a dynamic send when it declines
(`SendFallbackReason::SingletonClassSeen`), and its version cap turns a late invalidation into a permanent exit.

## Ownership

Checked 2026-12-26 before building. **Nobody has claimed it in public, and the ZJIT team has said it is a problem.**
That does not prove nobody is working on it privately.

- Shopify/ruby#1120 (tekknolagi) tracks this shape. It is open and has been unassigned since 2026-11-12.
- Keying the assumption by method (design a below) was prototyped twice and never merged: tekknolagi's
  `singleton-class-shadowing-invariant` (February) and the WIP `zjit-no-singleton-override` on Shopify/ruby
  (March). Both are about 8,900 commits behind master. In Shopify/ruby#945 XrXr called that approach too invasive,
  and the team shipped per-ISEQ feedback instead (ruby/ruby#16453), which is the `was_invalidated_for_singleton_class_creation`
  back-off described above.
- ruby/ruby#19658 (use `no_side_exits` to skip the patch point) was closed: XrXr wrote that this is indeed a problem
  and that the team would tone down the speculation, but not that way. #19669 (class-pointer check instead of a
  dynamic send) was stacked on it and closed without a recorded reason. #19617 (bounded patch versions) was closed by
  k0kubun when its motivation went away; he said he would come back with a general approach.
- No open ruby/ruby PR touches `has_singleton_class_of` or the version limit.

Only Thomas writes on ruby/ruby. Nothing here was posted.

## Designs compared

| Design | What changes | For | Against |
| --- | --- | --- | --- |
| a. Key the assumption by class and method | only singletons that define, include or prepend a method compiled code relied on invalidate it | fewest invalidations | include and prepend chains, `method_missing` and refinements all need tracking; prototyped twice, called too invasive by XrXr; not rebuilt |
| b. Back off per class with a class-pointer guard | once a class had a singleton class, later compiles skip the patch point and check the receiver's class pointer instead of falling back to a dynamic send | YJIT's model; small; only receivers that really have a singleton class leave the fast path | one load and compare per send on that class |
| b + extra version | b, plus one version beyond the limit for an ISEQ whose final version a singleton class invalidated | ISEQs already at the limit get a guarded version instead of exiting forever | at most one more compile per ISEQ, bounded |
| `no_side_exits` for patch points (#19658) | skip the patch point in final versions | | rejected by XrXr; not used |

Design b needs a fix to the seen-test as well: `has_singleton_class_of` must stay true after the first fresh ISEQ
adds a patch point, or b only moves the loop. The prototype measures the three steps separately on one binary.

## Prototype

Two patches on master `9f677d0cb5`, both kept here and nowhere upstream:

- [zsc1-measured.patch](../../bench/upstream/zsc1/zsc1-measured.patch) is the measurement build. An environment
  variable `ZJIT_SC_MODE` turns on each step, so every step runs on one binary: bit 1 is the sticky seen-set, bit 2
  the class-pointer guard, bit 4 the extra version. Mode 0 is master's behaviour.
- [zsc1.patch](../../bench/upstream/zsc1/zsc1.patch) is the same change as a proposal: all three steps always on,
  no switch, and `SendFallbackReason::SingletonClassSeen` removed: 6 files, +99/−69, including the updated test snapshot.

What the proposal changes in `zjit/src/`:

1. **Sticky seen-set** (`invariants.rs`). `rb_zjit_invalidate_no_singleton_class` records the class in
   `Invariants::singleton_class_seen`, and `has_singleton_class_of` reads that set instead of testing whether the
   class's patch-point set is empty. The set follows GC compaction and is cleared when a class is freed, like the
   patch-point map next to it.
2. **Class-pointer guard** (`hir.rs`). At the eight send specializations that call `assume_no_singleton_classes`,
   a declined assumption no longer returns `SingletonClassSeen` (a dynamic send). The site keeps its
   specialization and, after the usual receiver guard, loads the receiver's `klass` and side-exits with
   `GuardNoSingletonClass` unless it is the profiled class. The guard stays even when the receiver's type is
   already known, because an object can get a singleton class after its type was established.
3. **One extra version** (`invariants.rs`, `codegen.rs`, `payload.rs`). When a singleton class would invalidate an
   ISEQ's live final version, the ISEQ gets `extra_versions = 1` and is invalidated anyway. Its next compile sees
   `was_invalidated_for_singleton_class_creation` and the seen class, so it guards instead of assuming, and the same
   class cannot invalidate it again. `iseq_version_limit(payload)` replaces `max_iseq_versions()` wherever the limit
   is checked. This step exceeds an explicit `--zjit-max-versions` by one, which is a question for the ZJIT team on
   its own.

**Open risk on 2026-12-26, since [confirmed](#the-class-guard-can-fail-on-every-call-that-question-is-settled): an exiting guard.** The guard is emitted with `recompile`, but at the version limit
codegen refuses to recompile (`codegen.rs`, the recompile-exit check), so a final version whose guarded site later
sees mostly singleton receivers would exit on each of them, where master's final version makes a dynamic send. Three
orderings of [final_guard_repro.rb](../../bench/upstream/zsc1/final_guard_repro.rb) did not reach it. In the kept
one, at `--zjit-max-versions` 2 and 4, ZJIT recompiled the site from profiles that already held decorated receivers,
so both builds made a megamorphic dynamic send and no guard ran; at 1, the proposal's guard exited 58 times while
master took 1.0M singleton patch-point exits (both builds also take about 1M exits from the `def` in the decorating
callee; outputs in the review archive). Not measured, then, rather than ruled out. A conservative variant would keep master's
dynamic send in final versions and guard only in earlier ones.

## Correctness

[correctness.rb](../../bench/upstream/zsc1/correctness.rb) prints one line per case; ZJIT's output must equal the
interpreter's. It first compiles its readers on plain receivers, then gives `Hash`, `Array` and `String` receivers
singleton classes in each way Ruby makes them: a non-shadowing singleton method (the http_accept_language shape),
shadowing `def`s, `define_singleton_method` between two sends, `extend`, singleton `prepend` and `include`, a module
that gains the method after `extend`, `method_missing`, `clone` (keeps the singleton class) and `dup` (drops it), a
proc that adds one, refinements, a Ractor and `GC.compact` every 20 rounds. Further cases target the guard: a reader
recompiled on plain receivers after an unrelated singleton class and then given a shadowing one, a receiver whose
type is known from a literal and that a callee shadows before the sends, and an `attr_reader`, an `attr_writer`, a
`Struct` member and `Proc#call`, each warmed on plain receivers and then given shadowing singletons.

**All 16 cases match the interpreter in 30 configurations**: the proposal, and the measurement build at modes 0 and
7, each at ZJIT call thresholds 1, 2 and 30 crossed with `--zjit-max-versions` 1, 2 and 4, plus YJIT. With the
proposal, each ZJIT run passes the class-pointer guard 4,518 to 9,992 times (`singleton_class_seen_guard_count`
counts guards passed) and exits from it 3 times. Which sites those three exits come from is not attributed, so the
suite shows correct results, not that each specialization reached the guard. Not covered: bmethods, and receivers
whose singleton class appears inside a JIT-to-JIT call chain deeper than one callee.

ZJIT's unit tests (`make zjit-test`): 2,290 of 2,290 pass with the proposal on a quiet orb, and with the measurement
build at mode 0. The snapshot of `test_skip_optimization_after_singleton_class_seen` changes as intended and is
updated in the patch, renamed `test_guard_class_after_singleton_class_seen`: both `s.length` calls compile to
`String#length` behind a `GuardBitEquals` on the receiver's class, and the guard after `proc.call` stays because the
proc gives `s` its singleton class. While other runs loaded the orb, `test_profile_frames_during_direct_jit_to_jit_entry`
failed in the full parallel run on both builds and passed alone on both; the cause is presumably a late SIGPROF, not
verified.

## Numbers

### Mastodon: the prototype closes about 91% of the gap the middleware delete closes

Mastodon on master `9f677d0cb5` with the measurement build, Rails main `24b33779f4`, single-threaded Puma on an
Intel Xeon Processor @ 2.60GHz (a1.xxlarge orb), the TD1 harness with its per-layer timing wrapper on, 3,000 warmup
and 2,500 measured requests of the TD1 route mix, mean server time. Four rounds, each arm once per round in a
different order. "Delete" is master with http_accept_language's middleware deleted, which removes the singleton
class and the parser key together; the share is (m0 − mode) / (m0 − delete), the share of that whole gap, not of an
isolated singleton cost.

| Round | m0 (master) | Delete | Mode 1: seen-set | Mode 3: + guard | Mode 7: + extra version |
| --- | ---: | ---: | ---: | ---: | ---: |
| a | 56.73 ms | 39.90 ms | 47.46 ms (55%) | 41.83 ms (89%) | 42.39 ms (85%) |
| b | 56.35 ms | 39.80 ms | 43.73 ms (76%) | 42.43 ms (84%) | 39.94 ms (99%) |
| c | 59.85 ms | 40.51 ms | 44.40 ms (80%) | 43.26 ms (86%) | 42.15 ms (92%) |
| d (quiet orb) | 52.02 ms | 38.51 ms | 41.49 ms (78%) | 39.38 ms (94%) | 40.24 ms (87%) |
| mean | 56.24 ms | 39.68 ms (0.706) | 44.27 ms (72%) | 41.72 ms (88%) | 41.18 ms (91%) |

- **m0 varies more than its first A/A suggests**: b/a 0.993, but c/a 1.055 and d/a 0.917. The fixed arms vary less
  (delete 38.5–40.5 ms, m7 39.9–42.4 ms), so the mean row is the fairest summary. Why m0 varies (for example which
  ISEQs reach the version limit first) was not traced.
- **Mode 7 stays 1.5 ms (3.8%) above delete.** Its stats run still takes 1.74M exits.
- **Mastodon cannot separate modes 3 and 7**: their difference is inside the round-to-round spread. The extra version
  shows in the F1 repro (400k exits at mode 3, 420 at mode 7); how many Mastodon ISEQs need it was not counted.
- Memory, stats runs: master 32.5 MB of ZJIT allocations and a 42.0 MB code region, mode 7 29.5 MB and 38.1 MB.
- YJIT on the same master build: 38.46 ms, with the middleware deleted 39.05 ms (1.015, one pair). Mode 7 is
  1.07× YJIT; master's ZJIT is 1.46×.
- Round a ran while the stray build service kept one core busy (see Data); round d repeats it on a quiet orb and is
  3.5–13% faster than round a in every arm.

### Repros: the proposal behaves like mode 7

| Repro | master (mode 0) | mode 7 | proposal |
| --- | --- | --- | --- |
| respec_repro.rb | 436,296 exits, 416,325 singleton; 13.1M dynamic sends | 19,971 exits; 14.4M guards passed, 0 failed; 41 invalidations | 19,971 exits; 14.4M guards passed, 0 failed |
| f1_noreset.rb | 400,415 exits, 400,000 singleton | 420 exits; 1.2M guards passed, 0 failed; one extra version | 420 exits; 1.2M guards passed, 0 failed; one extra version |

The proposal has no `nosc_*` counters (they are measurement-build additions), so its invalidations are not shown.

### Mixed classes: whole-loop times

[mixed_repro.rb](../../bench/upstream/zsc1/mixed_repro.rb) builds 200 fresh receivers per round, gives a share of
them a non-shadowing singleton class with `extend`, then reads each; the timed loop includes the decoration. Two
interleaved runs each, without stats:

| Receivers with a singleton class | `Node`, master | `Node`, proposal | `Hash`, master | `Hash`, proposal |
| ---: | --- | --- | --- | --- |
| 0% | 0.729, 0.755 s | 0.743, 0.737 s | 0.816, 0.818 s | 0.819, 0.816 s |
| 1% | 1.014, 1.013 s | 0.946, 0.964 s | 0.975, 0.974 s | 0.982, 0.986 s |
| 10% | 1.588, 1.576 s | 1.481, 1.414 s | 1.457, 1.444 s | 1.431, 1.434 s |
| 50% | 3.342, 3.273 s | 3.137, 3.134 s | 3.345, 3.388 s | 3.168, 3.182 s |
| 100% | 5.423, 5.586 s | 5.315, 5.389 s | 5.781, 6.071 s | 6.178, 5.555 s |

These are whole-loop times, most of them `extend`; they show no loss for the proposal in this shape, nothing about
guard behaviour. The worst case for the guard is the open risk under Prototype.

### ruby-bench Rails benchmarks: no consistent regression observed

ruby-bench `ad736c2`, measurement build at mode 0 and mode 7, 15 warmup and 10 measured iterations by default
(activerecord ran 86, 86 and 88 measured iterations), interleaved, a second mode 0 arm as A/A. Mean iteration time:

| Benchmark | m0 | m7 | m0 again | m0/m7 | A/A m0/m0 |
| --- | ---: | ---: | ---: | ---: | ---: |
| activerecord | 96.5 ms | 97.5 ms | 96.0 ms | 0.989 | 1.005 |
| erubi-rails | 564.0 ms | 598.3 ms | 560.3 ms | 0.943 | 1.006 |
| lobsters | 664.9 ms | 628.6 ms | 603.3 ms | 1.058 | 1.102 |
| railsbench | 1610.4 ms | 1562.8 ms | 1570.2 ms | 1.030 | 1.026 |
| shipit | 1052.0 ms | 1045.4 ms | 1046.1 ms | 1.006 | 1.006 |

erubi-rails looked 6% slower, so it ran again with two arms of each mode: m0 578.7 and 556.8 ms, m7 571.8 and
548.8 ms; the loss reversed. Lobsters in the same rerun: m0 605.0 and 594.5 ms, m7 602.3 and 636.1 ms. Identical
arms differ by up to 10% with p < 0.001 under ruby-bench's per-iteration Welch test, so this setup cannot resolve
smaller losses. In erubi-rails the two modes barely differ in what ZJIT does: over a whole run master makes 1,006
`SingletonClassSeen` dynamic sends and takes 61 singleton exits, mode 7 takes one singleton exit (261,855 exits in
total); compiled ISEQs 944 and 945, invalidations 213 and 216. The other four benchmarks' singleton counts were not
taken.

## App-side fix without a new Ruby

**In the checks below, an app that never calls `env.http_accept_language` behaves the same with the middleware
deleted by one line:**

```ruby
config.middleware.delete HttpAcceptLanguage::Middleware
```

Deleting the middleware removes both the singleton method and the `"http_accept_language.parser"` env key. A search
of both apps and every gem in their bundles finds one reader of that key: the gem's own controller helper
(`EasyAccess#http_accept_language`), which falls back to `Parser.new` when the key is missing. Mastodon overrides that
helper in `Localized` with its own `Parser`, and Loomio builds its own `Parser` in `LocalesHelper`; neither app uses
the gem's `AutoLocale`.

[hal_delete_check.rb](../../bench/upstream/zsc1/hal_delete_check.rb) sends signed-out requests under seven
`Accept-Language` headers (none, `de`, a weighted `fr-CH` list, `ja`, `pt-BR`, the unknown `xx`, and `*`) and records
status, `Location`, `Content-Language`, `<html lang>` and a digest of the body. Before hashing, the body is scrubbed of
CSP nonces, CSRF tokens, hex strings of 32 or more characters and digit runs of 10 or more, so differences inside
those would not show.

| App | Requests | Second base run | Line in an initializer | Line in `config/application.rb` |
| --- | --- | --- | --- | --- |
| Mastodon | 28: `/about`, `/explore`, `/auth/sign_in`, `/api/v2/instance`, all 200 | identical | identical | identical |
| Loomio | 35: `/dashboard` and a group page (14, 200), a discussion and a poll (14, 403), `/` (7, 302 to `/dashboard`) | identical | identical | identical |

The pages resolved locales per header in every run (`de`, `fr`, `ja`, `pt-BR`, and the default for none, `xx` and
`*`). Signed-in pages, where the user's saved locale applies, were not checked. The edits were made only in
Lowrail's disposable app copies (`TD1_HAL_DELETE=1` and `TD1_HAL_DELETE_APP=1`).

**Loomio on Ruby 4.1.0: 23% less ZJIT server time with the line** (mean of pairs a–d 29.49 → 22.74 ms, ratio 0.771).
Single-threaded Puma, 3,000 warmup and 2,500 measured requests, interleaved:

| Run | ZJIT base | ZJIT delete | Ratio |
| --- | ---: | ---: | ---: |
| a | 29.29 ms | 23.02 ms | 0.786 |
| b | 29.66 ms | 22.10 ms | 0.745 |
| c | 30.32 ms | 22.95 ms | 0.757 |
| d (quiet orb) | 28.67 ms | 22.87 ms | 0.798 |
| e base (quiet orb), against delete d | 29.55 ms | 22.87 ms | 0.774 |

A/A: base b/a 1.013 and e/d 1.031, delete b/a 0.960. The quiet pair d (0.798) is milder than a–c (0.745–0.786).
Base b's warmup paused for 50 minutes (07:50 to 08:40 UTC, the orb was idle); its measured requests were not
affected. YJIT, one pair on the loaded orb: 26.08 → 22.60 ms (0.866), not repeated; with the line, ZJIT run a is
1.019× that YJIT run. `--zjit-stats`: the base run takes 48.9M singleton exits (98.3% of all exits) and 15.4M
`SingletonClassSeen` dynamic sends; with the line, 0.84M exits in total.

Contribution policies, for whoever decides:

- **Mastodon** (`AI_POLICY.md`) bars PRs opened by agents and AI-generated comments, and does not accept PRs or
  issues that come from running AI tools over the codebase. Facts only here; nothing is drafted.
- **Loomio** (`CONTRIBUTING.md`) asks for an issue first. Its `AGENTS.md` requires approval before every commit, no
  agent names in project metadata, and a Performance impact section in PRs. No issue or PR is drafted; that is
  Thomas's call.

## Reach

**On the routes traced, http_accept_language was the only per-request source of singleton classes on `Hash`,
`Array` or `String` in the four apps.** A TracePoint in Lowrail's TD1 harness (`TD1_SC_TRACE=1`) counts C-call
events inside requests on non-Module receivers: `singleton_method_added` (fired by `def obj.x` and
`define_singleton_method`), `extend` and `singleton_class`. These are events, not distinct singleton classes, and the
trace misses singleton classes made inside C code or by a bare `class << obj`. Ruby 4.1.0 interpreter, each app's TD1
route mix; the counts are divided by all 1,203–1,209 requests a run served, warmup and setup requests included.
Mastodon and Loomio without the line are the positive control: one `Hash` event per request, none with it.

| App | Per request | Receiver class | Source |
| --- | ---: | --- | --- |
| Mastodon | 1.0 | `Hash` (Rack env) | http_accept_language middleware |
| Mastodon | 172 | 16 serializer classes (`REST::StatusSerializer` 36, `REST::AccountSerializer` 28, …) | active_model_serializers 0.10.16 `Serializer#initialize`: `define_singleton_method scope_name` |
| Mastodon | 12.1 | `Paperclip::Attachment` | kt-paperclip 8.0.1, storage module `extend` per attachment |
| Loomio | 1.0 | `Hash` (Rack env) | http_accept_language middleware |
| Loomio | 29.2 | `Nokogiri::XML::Text`, `NodeSet`, `Element` and two more | nokogiri 1.19.7 `Document#decorate` (Loofah decorators) |
| Loomio | 8.7 | 14 serializer classes | Loomio's active_model_serializers fork: 8.7 `singleton_method_added` and 7.8 `singleton_class` events |
| Loomio | 0.7 | `ActiveRecord::Relation` | Active Record `extending` |
| Discourse | 19.5 | `TopicPoster` (an `OpenStruct`) | ostruct 0.6.3, `singleton_method_added` events, two per member |
| Discourse | 3.5 | Nokogiri nodes | nokogiri `Document#decorate` |
| Lobsters | 0 | | one `ActionView::Base#extend` per 1,000 requests |

The other sources put singleton classes on instances of gem or app classes, mostly on every instance of that class,
so call sites see many receiver classes rather than one class that later gets a singleton. How much ZJIT time they
cost, with or without the proposal, was not measured; per-request `define_singleton_method` and `extend` also cost a
new class per object under any JIT. Trace output: `runs/2026-12-26-reach41` in the main archive. The tracer's site
column names the frame that made the call or its caller, so the sources above were read from the gem code.

## Recommendation

1. **ZJIT: on hold, nothing to post** (Thomas, 2027-01-01). Don't propose the seen-set or the class guard; the reasons and
   the next step are under [Paused](#paused-on-2027-01-01-state-on-master-94247e33fe).
2. **Loomio: no issue (Thomas, 2027-01-01).** The one-line delete saves 23% of ZJIT server time on Ruby 4.1.0, but
   most apps will probably stay on YJIT for now, and there we have one unrepeated pair (26.08 → 22.60 ms). Signed-in
   pages are unchecked too.
3. **Mastodon: facts only.** Its AI policy bars agent contributions. The same line removes 29% of its ZJIT server time
   on master (56.2 → 39.7 ms, four rounds); in one YJIT pair it changed nothing (1.015).
4. **The gem**: iain/http_accept_language#80 (another contributor, open) adds an opt-out; the gem has had no release
   since 2017. No PR of our own: it would repeat #80. Our Mastodon and Loomio numbers and the one-line delete were
   posted there on 2027-01-01 with Thomas's OK (issuecomment-8291035946).

No queue item: the ZJIT change is Thomas's to raise with its owners, and the app-side lines are app contributions
under those apps' policies.

## Data

Raw runs are in lowrail-data: [runs-2026-12-26.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/726d076d99f6c38ff7f2f908b83e941952fcf975/bench/upstream/zsc1/runs-2026-12-26.tar.xz) (23.6 MB; path, size and SHA-256 in
[data.tsv](../../data.tsv)). Inside it, under `runs/`:

| Directory | What |
| --- | --- |
| `2026-12-26-mech41` | Mastodon on 4.1.0 with `--zjit-max-versions=64`, with and without the line, `--zjit-stats` |
| `2026-12-26-mastodon-m9f` | Mastodon on master: stats runs at modes 0 and 7; timing rounds a–d of m0, m1, m3, m7 and delete; the YJIT pair |
| `2026-12-26-loomio41` | Loomio on 4.1.0: ZJIT pairs a–d, base e, the YJIT pair, stats runs |
| `2026-12-26-halcheck`, `2026-12-26-halcheck2` | behaviour checks; `halcheck2` is the full one cited above |
| `2026-12-26-reach41` | singleton-class traces of the four apps |
| `2026-12-26-correctness` | correctness suite outputs, repro counters, mixed-instance timings |
| `2026-12-26-rubybench` | ruby-bench tables, logs and the erubi-rails stats runs |

Review fixes added a second archive, [runs-2026-12-26-review.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/239b1555241510cdb3a2903c442d4818f50b7301/bench/upstream/zsc1/runs-2026-12-26-review.tar.xz) (2.8 MB, also in data.tsv): the 4.1.0 stats runs with a larger code region (`2026-12-26-mech41b`), the
behaviour check with `Location` and Loomio's group, discussion and poll pages (`2026-12-26-halcheck3`), and under
`2026-12-26-review` the widened correctness suite, every repro configuration cited above, `final_guard_repro.rb`
outputs and HIR, ZJIT unit-test logs, and receipts: the stray service's journal, the measured binary's size, date and
SHA-256 with its tree diff (equal to `zsc1-measured.patch`), and the CPU model. The earlier `2026-12-26-mech41` limit-64 runs and
`mech41b/superseded-exec64` filled ZJIT's 64 MiB code region (`--zjit-exec-mem-size`; raising `--zjit-mem-size`
alone does not lift it) and are superseded; `2026-12-26-halcheck` and `halcheck2` are superseded by
`halcheck3`.

All timing ran on the a1.xxlarge orb (Intel Xeon Processor @ 2.60GHz, 16 CPUs), server on cores 2–5 and the driver
on cores 8–9. Every timing run was checked for orb pauses: no wall-clock gap over 30 s in the server log after
warmup. **One caveat on the timing:** from 07:05 to 09:44 UTC a build service on the orb failed at `make install`
and restarted (149 starts in its journal), each start reconfiguring the tree and using about 20–40 s of CPU. The
installed Ruby under test is dated 07:20 and its SHA-256 is in the receipts; the service's `make install` failed each
time, but the archive cannot prove the binary was never touched in between. Loomio pairs a–c, the Loomio YJIT pair,
the master stats runs and Mastodon round a ran during it; Mastodon round d and Loomio d and e repeat them on a quiet
orb.

Tools here: [correctness.rb](../../bench/upstream/zsc1/correctness.rb),
[hal_delete_check.rb](../../bench/upstream/zsc1/hal_delete_check.rb),
[respec_repro.rb](../../bench/upstream/zsc1/respec_repro.rb), [f1_noreset.rb](../../bench/upstream/zsc1/f1_noreset.rb),
[mixed_repro.rb](../../bench/upstream/zsc1/mixed_repro.rb),
[final_guard_repro.rb](../../bench/upstream/zsc1/final_guard_repro.rb), and in the TD1 harness `TD1_HAL_DELETE`,
`TD1_HAL_DELETE_APP` (app copies only), `TD1_SC_TRACE`, `TD1_RUBY` and `run.sh --port`.
