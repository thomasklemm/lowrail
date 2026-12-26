# One Hash singleton class per request under ZJIT (ZSC1)

**A small ZJIT change removes about 90% of what one per-request `Hash` singleton class costs Mastodon** (56.2 →
41.2 ms mean server time; 39.7 ms with no singleton class at all), and an app can remove all of it today with one
line. Nothing has gone upstream: the ZJIT patch is kept here for Thomas to raise with the ZJIT team, and the app line
is a contribution Mastodon's policy bars and Loomio asks to discuss in an issue first.

TD1 found that http_accept_language's middleware makes ZJIT side-exit about 28,000 times per Mastodon request. This
record explains why the exits never stop (re-speculation, then the version limit), compares fixes, prototypes one on
master `9f677d0cb5` in three steps (a sticky seen-set, a class-pointer guard, one extra version), checks it for
correctness and regressions, measures the app-side line in Mastodon and Loomio, and checks whether other apps create
singleton classes per request.

## Why the exits persist: re-speculation drives ISEQs to the version limit

`HttpAcceptLanguage::Middleware#call` runs `def env.http_accept_language` on every request, so every request gives
one Rack env `Hash` a singleton class. ZJIT compiles sends to `Hash` behind a `PatchPoint(NoSingletonClass(Hash))`,
and creating that singleton class invalidates every version that holds such a patch point. Two things then keep the
exits going, on Ruby 4.1.0 and on master `9f677d0cb5` alike (the three functions involved are identical):

1. **Re-speculation.** An ISEQ invalidated this way should back off: `assume_no_singleton_classes` declines when the
   ISEQ was invalidated for singleton class creation and `has_singleton_class_of(Hash)` is true. But
   `has_singleton_class_of` is true only while the class's patch-point set is empty, and the first ISEQ compiled
   afterwards adds a patch point. From then on, invalidated ISEQs assume no singleton class again, and the next
   request invalidates them again.
2. **The version limit makes the exit permanent.** Each invalidation spends one of an ISEQ's four versions
   (`--zjit-max-versions`). At the limit, `invalidate_iseq_version` refuses to invalidate, but the patch point has
   already been rewritten into a jump to its side exit, so the final version exits there on every call and finishes
   the method in the interpreter. ISEQs that spent their versions on something else (constants, method
   redefinition, recompile exits) reach this state on their first singleton invalidation.

Both parts show up separately in small repros on master and together in Mastodon:

| Run | Exits | Singleton exits | Notes |
| --- | ---: | ---: | --- |
| [respec_repro.rb](../../bench/upstream/zsc1/respec_repro.rb), master | 436k | 416k | 243 re-speculations, 63 invalidations refused at the limit, 13.1M dynamic sends |
| same, sticky seen-set (mode 1) | — | 0 | the set alone stops the loop when no ISEQ is already at the limit |
| [f1_noreset.rb](../../bench/upstream/zsc1/f1_noreset.rb) (F1 repro without reset), master | 400k | 400k | unchanged at modes 1 and 3: the ISEQ was at the limit before its first singleton invalidation |
| same, mode 7 (one extra version) | 420 | — | 1.2M class-pointer guards run, 0 fail |
| same, `--zjit-max-versions=8` | 0 | 0 | a higher limit alone also ends it here |
| Mastodon, Ruby 4.1.0, default limit (TD1) | 157.0M | — | |
| Mastodon, 4.1.0, `--zjit-max-versions=64` | 15.8M | 12.5M | 6,193 invalidations (default 3,513), code region full at 67 MB, dynamic sends 534M (267M) |
| Mastodon, 4.1.0, limit 64, middleware deleted | 1.56M | — | 1,018 invalidations |
| Mastodon, master, default (mode 0) | 152.2M | 150.46M (98.8%) | 29.5M sends fell back for `SingletonClassSeen`, 3,507 invalidations |
| Mastodon, master, mode 7 | 1.74M | — | 2,214 invalidations, code region 38 MB (42 MB) |

Mastodon counts are from `--zjit-stats` over the same 3,000 warmup and 2,500 measured requests; repro modes are the
prototype's `ZJIT_SC_MODE` bits (see Prototype). Raising the limit to 64 cuts
exits tenfold but leaves 12.5M singleton exits and fills the code region: re-speculation alone keeps recompiling,
so the limit is a symptom, not the cause.

**YJIT avoids most of the cost for two reasons**, not because its bookkeeping differs: its `has_singleton_class_of`
has the same empty-set test. YJIT uses the no-singleton assumption only to skip a class guard on `Array`, `Hash` and
`String` receivers whose class is already known, and when it declines it emits that class-pointer guard instead
(`jit_guard_known_klass`), so only receivers that really have a singleton class leave the fast path. And YJIT has no
per-ISEQ version cap for invalidated blocks: an invalidated block is regenerated on its next call, so an invalidation
costs a recompile, not a permanent exit. ZJIT instead falls back to a dynamic send when it declines
(`SendFallbackReason::SingletonClassSeen`), and its version cap turns a late invalidation into a permanent exit.

## Ownership

Checked 2026-12-26 before building. **Nobody is working on it now, and the ZJIT team has said it is a problem.**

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
  no switch, and `SendFallbackReason::SingletonClassSeen` removed: 6 files, +99/−68, including the updated test snapshot.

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
   is checked.

## Correctness

[correctness.rb](../../bench/upstream/zsc1/correctness.rb) covers the cases the request listed, on `Hash`, `Array`
and `String` receivers whose readers were compiled before the singleton class appeared: a non-shadowing singleton
method (the http_accept_language shape), shadowing `def`s, `extend`, singleton `prepend` and `include`, a module that
gains the method after `extend`, `method_missing`, `clone` (keeps the singleton class) and `dup` (drops it),
refinements, a Ractor, `GC.compact` every 20 rounds, a receiver that gets its singleton class between two sends, a
callee that adds one to a receiver whose type the caller knows, and a proc call. Each case prints its results;
ZJIT's output must equal the interpreter's.

**The proposal matches the interpreter in all ten configurations**, all 15 cases: ZJIT at call thresholds 1, 2 and
30 crossed with `--zjit-max-versions` 1, 2 and 4, and YJIT on the same binary. In each ZJIT run the class-pointer guard ran 4,440 to 5,095
times and failed exactly 3 times, on the receivers whose singleton class shadows the method, which then took the
interpreter's path and returned the shadowing result. The measurement build matched the interpreter in all 24
configurations tried earlier, at modes 0, 1, 3 and 7. Results: `runs/2026-12-26-correctness` in the archive (see Data).

ZJIT's unit tests (`make zjit-test`): 2,290 run, 2,289 pass with the proposal. The snapshot of
`test_skip_optimization_after_singleton_class_seen` changes as intended and is updated in the patch, renamed
`test_guard_class_after_singleton_class_seen`: both `s.length` calls now compile to `String#length` behind a
`GuardBitEquals` on the receiver's class, and the guard after `proc.call` stays because the proc gives `s` its
singleton class. `test_profile_frames_during_direct_jit_to_jit_entry` failed in the full parallel run on this orb
with the proposal and identically on the measurement build at mode 0, master's behaviour (it waits for a SIGPROF that a loaded machine delivers late);
it passes alone on both, three times each.

## Numbers

### Mastodon: the prototype recovers about 90% of the removable cost

Mastodon on master `9f677d0cb5` with the measurement build, Rails main `24b33779f4`, single-threaded Puma, 3,000
warmup and 2,500 measured requests of the TD1 route mix, mean server time. Four rounds, each arm once per round in a
different order. "Delete" is master with http_accept_language's middleware deleted, the cost with no singleton class
at all; the share recovered is (m0 − mode) / (m0 − delete).

| Round | m0 (master) | Delete | Mode 1: seen-set | Mode 3: + guard | Mode 7: + extra version |
| --- | ---: | ---: | ---: | ---: | ---: |
| a | 56.74 ms | 39.90 ms | 47.46 ms (55%) | 41.83 ms (89%) | 42.39 ms (85%) |
| b | 56.35 ms | 39.81 ms | 43.73 ms (76%) | 42.43 ms (84%) | 39.94 ms (99%) |
| c | 59.85 ms | 40.51 ms | 44.40 ms (80%) | 43.27 ms (86%) | 42.15 ms (92%) |
| d (quiet orb) | 52.02 ms | 38.51 ms | 41.49 ms (78%) | 39.38 ms (94%) | 40.25 ms (87%) |
| mean | 56.24 ms | 39.68 ms (0.706) | 44.27 ms (72%) | 41.72 ms (88%) | 41.18 ms (91%) |

- **m0 varies more than its A/A suggests**: b/a 0.993, but c/a 1.055 and d/a 0.917. Master's state after warmup
  depends on which ISEQs hit the version limit first. The fixed arms vary less (delete 38.5–40.5 ms, m7
  39.9–42.4 ms), so the mean row is the fairest summary.
- **Mode 7 leaves 1.5 ms (3.8%) above delete.** Its runs still take 1.74M exits and the guards cost a load and a
  compare per guarded send.
- **Mastodon cannot separate modes 3 and 7**: their difference is inside the round-to-round spread. The extra version
  matters where an ISEQ reached the limit before its first singleton invalidation, as in the F1 repro (400k exits at
  mode 3, 420 at mode 7); how many Mastodon ISEQs are in that state was not counted.
- YJIT on the same master build: 38.46 ms, with the middleware deleted 39.05 ms (1.015, one pair). Mode 7 is
  1.07× YJIT; master's ZJIT is 1.46×.
- Round a ran while the stray build service kept one core busy; round d repeats it on a quiet orb.

### Repros: the proposal behaves like mode 7

| Repro | master | mode 7 | proposal |
| --- | --- | --- | --- |
| respec_repro.rb | 436,296 exits, 416,325 singleton; 13.1M dynamic sends | 19,971 exits; 14.4M guards, 0 fail | identical to mode 7 |
| f1_noreset.rb | 400,415 exits, 400,000 singleton | 420 exits; 1.2M guards, 0 fail | identical to mode 7 |

### Mixed classes: guarding is not slower than master's dynamic send

[mixed_repro.rb](../../bench/upstream/zsc1/mixed_repro.rb) gives a share of fresh receivers per round a
non-shadowing singleton class, the pattern of Loofah-decorated nodes and per-instance `define_singleton_method`.
Two interleaved runs each, without stats:

| Receivers with a singleton class | `Node`, master | `Node`, proposal | `Hash`, master | `Hash`, proposal |
| ---: | --- | --- | --- | --- |
| 0% | 0.729, 0.755 s | 0.743, 0.737 s | 0.816, 0.818 s | 0.819, 0.816 s |
| 1% | 1.014, 1.013 s | 0.946, 0.964 s | 0.975, 0.974 s | 0.982, 0.986 s |
| 10% | 1.588, 1.576 s | 1.481, 1.414 s | 1.457, 1.444 s | 1.431, 1.434 s |
| 50% | 3.342, 3.273 s | 3.137, 3.134 s | 3.345, 3.388 s | 3.168, 3.182 s |
| 100% | 5.423, 5.586 s | 5.315, 5.389 s | 5.781, 6.071 s | 6.178, 5.555 s |

The singleton receivers take ZJIT's existing polymorphic path; the new guard never failed in these runs
(`exit_guard_no_singleton_class` 0). Most of the time at high shares is `extend` itself.

### ruby-bench Rails benchmarks: no regression at ruby-bench's resolution

ruby-bench `ad736c2`, measurement build at mode 0 and mode 7, 15 warmup and 10 measured iterations, interleaved, a
second mode 0 arm as A/A. Mean iteration time:

| Benchmark | m0 | m7 | m0 again | m0/m7 | A/A m0/m0 |
| --- | ---: | ---: | ---: | ---: | ---: |
| activerecord | 96.5 ms | 97.5 ms | 96.0 ms | 0.989 | 1.005 |
| erubi-rails | 564.0 ms | 598.3 ms | 560.3 ms | 0.943 | 1.006 |
| lobsters | 664.9 ms | 628.6 ms | 603.3 ms | 1.058 | 1.102 |
| railsbench | 1610.4 ms | 1562.8 ms | 1570.2 ms | 1.030 | 1.026 |
| shipit | 1052.0 ms | 1045.4 ms | 1046.1 ms | 1.006 | 1.006 |

erubi-rails looked 6% slower, so it ran again with two arms of each mode: m0 578.7 and 556.8 ms, m7 571.8 and
548.8 ms. Lobsters in the same rerun: m0 605.0 and 594.5 ms, m7 602.3 and 636.1 ms. The two identical m0 arms
differ by up to 10% with p < 0.001 under ruby-bench's per-iteration Welch test, so differences of that size between
processes are noise here. In erubi-rails the two modes compile nearly the same code: over a whole run master makes
1,006 `SingletonClassSeen` dynamic sends and takes 61 singleton exits, mode 7 takes one exit; compiled ISEQs 944 and
945, invalidations 213 and 216. These benchmarks create almost no singleton classes, so the change has little to
act on in either direction. They ran on the measurement build, whose mode 7 the proposal matches counter for counter on both repros.

## App-side fix without a new Ruby

**An app that never calls `env.http_accept_language` can delete the middleware with one line and behave the
same.** The gem's `EasyAccess` (included into controllers by its railtie) falls back to `Parser.new` when the env
key is missing, and both apps build their own `Parser` anyway; no app or gem code in either bundle reads the env key.

```ruby
config.middleware.delete HttpAcceptLanguage::Middleware
```

[hal_delete_check.rb](../../bench/upstream/zsc1/hal_delete_check.rb) sends 28 signed-out requests (four
locale-sensitive pages, one of them Mastodon's `/api/v2/instance`, under seven `Accept-Language` headers including
none, `*` and an unknown language) and records status, `Content-Language`, `<html lang>` and the body with per-request
tokens (CSP nonces, CSRF tokens) masked. Against the base run:

| App | Second base run | Line in an initializer | Line in `config/application.rb` |
| --- | --- | --- | --- |
| Mastodon | 28 of 28 identical | 28 of 28 identical | 28 of 28 identical |
| Loomio | 28 of 28 identical | 28 of 28 identical | 28 of 28 identical |

Locales were resolved per header in all runs (`de`, `fr`, `ja`, `pt-BR`, and the default for `xx` and `*`).

The edits were made only in Lowrail's disposable app copies (`TD1_HAL_DELETE=1` and `TD1_HAL_DELETE_APP=1`).

**Loomio on Ruby 4.1.0 spends 23% less server time under ZJIT with the line**, and then runs at YJIT's speed. Mean
server time over 2,500 measured requests after 3,000 warmup requests, single-threaded Puma, interleaved:

| Pair | ZJIT base | ZJIT delete | Ratio |
| --- | ---: | ---: | ---: |
| a | 29.29 ms | 23.02 ms | 0.786 |
| b | 29.66 ms | 22.10 ms | 0.745 |
| c | 30.32 ms | 22.95 ms | 0.757 |
| d (quiet orb) | 28.67 ms | 22.87 ms | 0.798 |
| d delete against e base (quiet orb) | 29.55 ms | 22.87 ms | 0.774 |

A/A: base b/a 1.013 and e/d 1.031, delete b/a 0.960. YJIT, one pair: 26.08 → 22.60 ms (0.866); with the line, ZJIT
is 1.019× YJIT. `--zjit-stats`: the base run takes 48.9M singleton exits (98.3% of all exits) and 15.4M dynamic sends
for `SingletonClassSeen`; with the line the run takes 0.84M exits in total. Pairs a to c and the YJIT pair ran while a
stray build service kept one of 16 cores busy (see Data); the quiet-orb runs d and e agree with them within 2%.

Contribution policies, for whoever decides:

- **Mastodon** (`AI_POLICY.md`) bars PRs opened by agents and AI-generated comments, and does not accept PRs or
  issues that come from running AI tools over the codebase. Facts only here; nothing is drafted.
- **Loomio** (`CONTRIBUTING.md`) asks for an issue first. Its `AGENTS.md` requires approval before every commit, no
  agent names in project metadata, and a Performance impact section in PRs. No issue or PR is drafted; that is
  Thomas's call.

## Reach

**http_accept_language is the only per-request singleton class on `Hash`, `Array` or `String` in the four apps.**
A TracePoint in Lowrail's TD1 harness (`TD1_SC_TRACE=1`) counted `def obj.x`, `define_singleton_method`, `extend`
and `singleton_class` calls on non-Module receivers inside requests: Ruby 4.1.0 interpreter, 200 warmup and 1,000
measured requests of each app's route mix (per-request counts below include the warmup). Mastodon and Loomio
without the line are the positive control: both show one `Hash` singleton per request, and none with it.

| App | Per request | Receiver class | Source |
| --- | ---: | --- | --- |
| Mastodon | 1.0 | `Hash` (Rack env) | http_accept_language middleware |
| Mastodon | 172 | 16 serializer classes (`REST::StatusSerializer` 36, `REST::AccountSerializer` 28, …) | active_model_serializers 0.10.16 `Serializer#initialize`: `define_singleton_method scope_name` |
| Mastodon | 12.1 | `Paperclip::Attachment` | kt-paperclip 8.0.1, storage module `extend` per attachment |
| Loomio | 1.0 | `Hash` (Rack env) | http_accept_language middleware |
| Loomio | 29.2 | `Nokogiri::XML::Text`, `NodeSet`, `Element` and two more | nokogiri 1.19.7 `Document#decorate` (Loofah decorators) |
| Loomio | 8.7 | 14 serializer classes | Loomio's active_model_serializers fork, per-instance singleton methods |
| Loomio | 0.7 | `ActiveRecord::Relation` | Active Record `extending` |
| Discourse | 19.5 | `TopicPoster` (an `OpenStruct`) | ostruct 0.6.3, two singleton methods per member |
| Discourse | 3.5 | Nokogiri nodes | nokogiri `Document#decorate` |
| Lobsters | 0 | | one `ActionView::Base#extend` per 1,000 requests |

The other sources put singleton classes on instances of gem or app classes, mostly on every instance of that class,
so call sites see many receiver classes rather than one class that later gets a singleton. How much ZJIT time they
cost was not measured; the mixed-instance repro above suggests the proposal does not make them slower. Per-request
`define_singleton_method` and `extend` also cost on their own, a new class per object, under any JIT; that cost was
not measured either. Trace output: `runs/2026-12-26-reach41` in the archive. The
tracer's site column names the frame that made the call, or its caller, so the sources above were read from the gem
code.

## Recommendation

1. **ZJIT: offer the three-step change to the ZJIT team as a design, not as a PR.** Shopify/ruby#1120 is the open
   issue for exactly this question and nobody holds it. The patch is small, follows YJIT's model and
   stays clear of what XrXr rejected (`no_side_exits`), and the first step stands alone: the sticky seen-set keeps
   `has_singleton_class_of` from forgetting a class as soon as a fresh ISEQ adds a patch point, which looks
   unintended, and recovers 72% of the cost by itself. ruby-bench's Rails benchmarks show no
   regression at their roughly 5% resolution. Only Thomas writes on ruby/ruby and Shopify/ruby; nothing is drafted
   there.
2. **Loomio: the one-line delete is ready to offer**, 23% less server time under ZJIT (13% in one YJIT pair) on Ruby
   4.1.0, with identical responses once per-request tokens are masked. Loomio asks for an issue first and a
   Performance impact section; Thomas decides whether to open one.
3. **Mastodon: facts only.** Its AI policy bars agent contributions. The same line removes 29% of its ZJIT server time
   on master (56.2 → 39.7 ms, four rounds); in one YJIT pair it changed nothing (1.015).
4. **The gem**: iain/http_accept_language#80 (another contributor, open) adds an opt-out; the gem has had no release
   since 2017. Nothing for us to add.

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

All runs used the a1.xxlarge orb, server on cores 2–5 and the driver on cores 8–9. Every timing run was checked for
orb pauses: no wall-clock gap over 30 s in the server log after warmup. **One caveat on the timing:** from 07:05 to 09:44 UTC a
build service on the orb failed at `make install` and restarted 152 times, each restart reconfiguring and keeping
about one of 16 cores busy. It did not touch the installed Ruby (dated 07:20, before the runs). Loomio pairs a–c, the
Loomio YJIT pair, the master stats runs and Mastodon round a ran during it; Mastodon round d and Loomio d and e
repeat them on a quiet orb and agree within the round-to-round spread.

Tools here: [correctness.rb](../../bench/upstream/zsc1/correctness.rb),
[hal_delete_check.rb](../../bench/upstream/zsc1/hal_delete_check.rb),
[respec_repro.rb](../../bench/upstream/zsc1/respec_repro.rb), [f1_noreset.rb](../../bench/upstream/zsc1/f1_noreset.rb),
[mixed_repro.rb](../../bench/upstream/zsc1/mixed_repro.rb), and in the TD1 harness `TD1_HAL_DELETE`,
`TD1_HAL_DELETE_APP` (app copies only), `TD1_SC_TRACE`, `TD1_RUBY` and `run.sh --port`.
