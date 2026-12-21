# EM1: validation messages walk the model's keys twice

Census 14's lead B ([rails-main-census-2026-11-30](../../../docs/upstream/rails-main-census-2026-11-30.md), "New
leads"): `ActiveModel::Error.generate_message` is 6–49% of every invalid-form request in 5 census apps. Queue item
[EM1](../pr-queue/items/EM1.md); branch `thomasklemm/error-message-skip-scoped-rewalk` on thomasklemm/rails, head
`d120739c72` (same tree as the measured `c2b3e2a970`; only the commit message changed), built on rails/rails main `8b77cc819b` (2026-11-30). a1.xxlarge orb, Intel(R) Xeon(R) Processor @
2.60GHz, 16 vCPUs.

## What is avoidable

When the model has no translation for a message (the default for most apps: `activemodel.errors.messages.blank` /
`activerecord.errors.messages.blank` don't exist, `errors.messages.blank` does), main makes two translate calls:

1. `I18n.translate(model_key_1, default: [model keys 2..n, scope.errors.messages.TYPE], throw: true)`: every
   default is a nested `I18n.translate(..., throw: true)` that throws a `MissingTranslation`.
2. `I18n.translate(model_key_1, default: [model keys 2..n, scope.errors.messages.TYPE, errors.attributes.ATTR.TYPE,
   errors.messages.TYPE])`: the same model keys again, then the generic ones.

Call 2 repeats all of call 1's misses. The census counter (`census14/count_errors.rb`) saw 7.7 lookups and 6.6 thrown
misses per message in call 1. Segment timing of one `blank` message on Ruby 4.0.10 (scratch, not a body number):
`model_name.human` 6.1 µs, `human_attribute_name` 15.4 µs, key building 3.9 µs, call 1 13.4 µs, call 2 23.3 µs, of
63.5 µs. `human_attribute_name` and `model_name.human` are needed for interpolation and stay.

## The change

Between call 1 and call 2, the branch tries `I18n.translate(model_key_1, default: [errors.attributes.ATTR.TYPE,
errors.messages.TYPE], throw: true)`. With the same key as call 2, fallback locales iterate and chained backends
answer as in call 2. The generic default is found without walking the model keys again. Call 2 stays as the last
step, so a missing translation still returns (or raises) the full "Options considered were" list.

Rejected first version: `I18n.translate(:"errors.attributes.ATTR.TYPE", default: :"errors.messages.TYPE", throw:
true)`, with the generic key as the key. The probe found result differences. With `I18n::Backend::Chain` and a
pluralized Hash at the generic key, main returned "can't be blank" and the first version returned the Hash.
`I18n::Backend::Base#translate` pluralizes the key's entry only when `:count` is set, and the default chain resolves
the remaining keys. Proc translations also received other options. Keeping `model_key_1` as the key removes both.

Readability: `flog` for `generate_message` 59.2 → 61.0; RuboCop Metrics (default config) AbcSize 43.5 → 45.0,
Cyclomatic 9 → 10, Perceived 10 → 11, MethodLength 32 → 36. These rise because the method gets one loop of two
lookups.

Described out loud: "Unless a `:message` was given, try the model's first key with the model's other keys as
defaults, then the same first key with the generic keys as defaults; return the first translation found."

## Exactness

Differential probe [`diff_probe.rb`](diff_probe.rb), output [`diff_probe.txt`](diff_probe.txt). Main's and the
branch's `generate_message` are loaded into one process and run on the same inputs, each side with a fresh backend
and a fresh translation set from the same seed. 20,000 seeded cases per run:

* backends: Simple, Fallbacks (`en`, `pt-BR → pt`), Pluralization, Cache (with a `MemoryStore`), KeyValue,
  `Chain(Simple, Simple)`, and Chain with Fallbacks over two Fallbacks backends;
* models: `Person`, subclass `Admin` (two `lookup_ancestors`), `ScopedPerson` (`i18n_scope :activerecord`), and
  `Thing` (Naming only, no `i18n_scope`, which skips the new branch);
* attributes `:title`, `:"contacts[0].title"` (indexed, rewritten) and `:base`; types `blank`, `too_short`
  (`count`) and an unknown `custom`;
* each of the 5–9 candidate keys, in `en`, `pt` and `pt-BR`, with a String with interpolations, a pluralization Hash,
  a Proc returning a String, a Proc returning nil, a Symbol link, or a String with a missing interpolation
  argument, on random Chain members;
* options: none, `count`, `:message` String, `:message` Symbol, `:message` Proc, `locale: :de` (not available);
  current locale `en`, `pt` or `pt-BR`;
* `I18n.exception_handler`: default, one that records its calls and returns a String, one that raises.

Compared: the result's class and value, or the exception's class and message; every exception-handler call
(exception class, locale, key, message); every Proc translation call (key, options without `:object`).

| i18n | values | results, exceptions, handler calls | Proc call count only | `:default` seen by a Proc only |
| --- | --- | ---: | ---: | ---: |
| 1.14.8 | all | 0 | 266 | 158 |
| 1.14.8 | no Procs | 0 | 0 | 0 |
| 1.15.2 | all | 0 | 266 | 158 |
| 1.15.2 | no Procs | 0 | 0 | 0 |

Accepted difference: a Proc translation at one of the candidate keys can be called a different number of times. Per case, branch minus main: −2 in 7 cases, −1 in 153, +1 in 99, +2 in 7. Procs at the model's keys run less or more often, and a Proc at a generic key (`errors.attributes.*`, `errors.messages.*`) that returns nil runs once more: in the generic lookup and again in the full one. The model's first key is also the key of the new lookup, so what sees that lookup's options gets `default: [generic keys]` where main passed the full list: a Proc stored at that key, `I18n::Backend::Fallbacks#on_fallback`, and `translation_metadata[:default]` from `I18n::Backend::Metadata` when a generic key answers. Main already calls such Procs more than once per message (calls 1 and 2), and the return value is used the same way. Proc translations returning nil mean "missing" on both sides.

Accepted boundary (thermos-sol R1, decided by the builder 2026-11-30, put to thermos-sol for its verdict): a Proc at the
model's first key whose result depends on the `:default` it receives can answer differently or raise.
[proc_default_probe.rb](proc_default_probe.rb) ([output](proc_default_probe.txt)): a pure Proc that returns nil unless
`:default` contains `errors.messages.custom`, then `"fallback through #{default.first}"`, gives main "fallback through
activemodel.errors.models.article.custom" and the branch "fallback through errors.attributes.title.custom"; a variant
that raises when the first default starts with `errors.` raises on the branch only (Simple, Fallbacks, Chain; i18n
1.14.8 and 1.15.2). No shape that skips the re-walk avoids this: `I18n.translate(nil, default: [generic keys])` (the
form `translation_helper.rb` uses) doesn't call that Proc in the new lookup, so where a generic key has a translation
it returns that instead of the Proc's answer to main's longer list. Why it is accepted rather than held: the `:default`
list is `generate_message`'s internal lookup chain (the method is `:nodoc:`; activemodel's `en.yml` names `model`,
`attribute`, `value` and `count` as what a message gets, not the defaults); Rails changed it before without a note, when
2176f4b30c (Rails 6.0) added the scoped lookup and a Proc at the first model key started being called with the shorter
list first; and main already gives such a Proc two different lists and takes whichever non-nil comes first. The body
says it in one sentence and the commit message names it.

Astra round (2026-11-30, head `c36278bed7`, evidence [astra/em1-astra-evidence.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/error_messages/astra/em1-astra-evidence.tar.xz)):
outside the Proc boundary, 48 of 207 cases per i18n version differ. 12 are a custom backend whose `translate` builds its
answer from `:default` (same generated-options boundary, without Procs). 36 change the configuration between the
scoped miss and the next lookup: a backend swap, `store_translations` or a locale switch from another thread, fiber or
the same caller ([astra/backend_swap_repro.rb](astra/backend_swap_repro.rb), rerun here on Ruby 4.0.10: main "new
scoped", branch "new generic"), and a scoped translation with a missing interpolation argument added mid-call (main
raises, the branch returns the generic message). Decision: accept both, no guards. The backend case joins the
boundary sentence in the body and commit message. The mid-call cases were first named in the commit message only, then also in the body at thermos-sol's request (DECISIONS: an accepted difference gets a sentence in the body): main runs
two lookups too and its answer also depends on what changed between them; only which keys the later lookup reads
differs, and no Rails API promises a snapshot across one message.

Checklist (DECISIONS): 1. singleton/prepend on arguments: the change adds no call on `base`, `attribute` or option
values (the new translate passes the same `options` Hash as call 1, splatted into a new Hash). 2. String/Array
subclasses: `attribute` is `to_s`'d before, `type` is interpolated as before. 3. implicit conversions: none added; the
interpolations into the two generic Symbols already ran on main, at the end. 4. calls added: one `I18n.translate`,
whose backend and handler behaviour the probe covers. 5. no user result adopted. 6. no iteration over user objects.
7. frozen: `options` is a fresh Hash from `merge!`; exceptions match in the probe. 8. load order unchanged; reads
`I18n.config` per call as before.

Where the change costs more ([em1_slowest.rb](em1_slowest.rb), `script/upstream-bench` on 4.0.10,
[body/em1/slowest-4010](body/em1/slowest-4010/table.md); one `Error#message` each):

| case | mode | main | A/A | branch | change | objects |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| model translation hits | interpreter | 307,026 | 0.02% | 312,048 | +1.6% | 69 → 73 |
| model translation hits | YJIT | 164,021 | 0.24% | 169,207 | +3.2% | 69 → 73 |
| no translation anywhere | interpreter | 807,751 | 0.00% | 975,452 | +20.8% | 161 → 198 |
| no translation anywhere | YJIT | 455,262 | 0.17% | 544,248 | +19.5% | 161 → 198 |

When the model's own translation hits, the two-element array of lookups and the two generic Symbols' Strings are
built before the first lookup returns (+4 objects, about 5,000 instructions). A shape with two `catch` blocks, the
second building its keys only when it runs, avoids this but repeats the block. That is the open readability question
for review. When no translation exists, the branch runs one more lookup (the generic keys) before the full one. That
case returns or raises "Translation missing", or reaches a custom exception handler, which can run in production.

Suites on the branch (Ruby 4.0.10): Active Model `rake test` 1,278 runs, 0 failures; Active Record (sqlite3)
validations/*, validations, nested_attributes, autosave_association 543 runs, 0 failures (1 skip, as on main); Action
View active_model_helper + form_helper 374 runs, 0 failures; RuboCop clean on both files.

The new test checks that a message with no translation lists all five keys considered. A plausible slip that ran the
final lookup only with the generic keys (`defaults = [defaults.first, *defaults.last(2)]`) fails it.

Rename: `033a4e7f27` → `c2b3e2a970` renamed the block variable `fallbacks` to `other_keys` and extended the test.
The disassembly of `error.rb` differs only in that local's name ([head-rename-disasm.diff](head-rename-disasm.diff)),
so measurements on `033a4e7f27` hold for `c2b3e2a970`.

## Measurements

### Micro: `script/upstream-bench`

[`em1_body.rb`](em1_body.rb): `errors.full_messages` on an `ActiveModel::Model` with three errors (`blank`,
`too_short` with count, `confirmation`), with a Simple backend and with a Fallbacks backend.

Ruby 4.0.10 ([body/em1/cg-4010](body/em1/cg-4010/table.md)), Callgrind instructions per call, base = mean of two
base runs:

| case | mode | main | A/A | branch | change |
| --- | --- | ---: | ---: | ---: | ---: |
| full_messages | interpreter | 2,639,284 | 0.08% | 2,369,786 | −10.2% |
| full_messages, fallbacks | interpreter | 3,203,895 | 0.09% | 2,898,878 | −9.5% |
| full_messages | YJIT (JIT-flat 6/6) | 1,459,619 | 0.25% | 1,320,292 | −9.5% |
| full_messages, fallbacks | YJIT (JIT-flat 6/6) | 1,828,645 | 0.01% | 1,662,652 | −9.1% |

Objects per call: 651 → 594 and 840 → 783 (−19 per message) in both modes, base twins equal.

Ruby master 0d399335b7, release build `--enable-zjit --enable-yjit optflags=-O3` (built by
`zjit_gap_bet/setup.sh ruby` into `~/rubies/master-0d399335b7`; `ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD
0d399335b7) +ZJIT +PRISM`) ([body/em1/cg-master](body/em1/cg-master/table.md)), every JIT window flat:

| case | mode | main | A/A | branch | change |
| --- | --- | ---: | ---: | ---: | ---: |
| full_messages | interpreter | 2,661,669 | 0.07% | 2,401,129 | −9.8% |
| full_messages, fallbacks | interpreter | 3,190,593 | 0.01% | 2,887,626 | −9.5% |
| full_messages | YJIT | 1,484,889 | 0.28% | 1,352,425 | −8.9% |
| full_messages, fallbacks | YJIT | 1,804,256 | 0.34% | 1,634,152 | −9.4% |
| full_messages | ZJIT | 1,710,951 | 0.02% | 1,559,116 | −8.9% |
| full_messages, fallbacks | ZJIT | 2,067,230 | 0.03% | 1,830,165 | −11.5% |

Objects per call on master: 651 → 594 and 807 → 747. This run's candidate worktree moved from `033a4e7f27` to
`c2b3e2a970` while the ZJIT cells ran. The two heads compile to the same instructions apart from one local's name,
so this doesn't change the numbers.

ZJIT wall time on master, head `c2b3e2a970` ([body/em1/wall-zjit](body/em1/wall-zjit/table.md)), `--wall 30`, core 3,
nothing else running, GC off, JIT-flat in all 90 processes:

| case | main | branch | change [95%] | A/A [95%] |
| --- | ---: | ---: | --- | --- |
| full_messages | 135.98 µs | 124.88 µs | −8.5% [−9.0%, −7.8%] | −0.3% [−1.5%, +0.5%] |
| full_messages, fallbacks | 174.78 µs | 157.75 µs | −9.8% [−10.5%, −9.0%] | −0.4% [−1.1%, +0.4%] |

### Requests: census apps on Ruby 4.0.10

`script/cpu-census` (patched Valgrind 3.19.0 in `/opt/c8-valgrind`) and `script/census` with fixed heap
(`census14/heap.sh`), `--only` the invalid-form workload of each app, corpus `censusb` set up on main `8b77cc819b`
([setup_4010.sh](requests/setup_4010.sh), [run_4010.sh](requests/run_4010.sh)). Main twice (A/A) and the branch
`033a4e7f27`. Raw: [cpu-census-em1.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/error_messages/requests/cpu-census-em1.tar.xz),
[census-alloc-em1.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/error_messages/requests/census-alloc-em1.tar.xz); table from [summary.rb](requests/summary.rb):

| app | workload | mode | main Ir | A/A | branch Ir | change |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| redprints-cfp | POST proposal invalid | interpreter | 11,581,819 | −1.18% | 10,390,559 | −9.76% |
| redprints-cfp | POST proposal invalid | YJIT | 6,257,718 | −0.11% | 5,688,361 | −9.05% |
| blog | POST article invalid (422) | interpreter | 15,774,144 | +0.28% | 14,717,780 | −6.83% |
| blog | POST article invalid (422) | YJIT | not JIT-flat, no claim | | | (−7.45%) |
| pingcrm | POST contact invalid | interpreter | 9,900,492 | −0.03% | 9,689,270 | −2.12% |
| pingcrm | POST contact invalid | YJIT | 6,161,386 | −0.30% | 6,019,161 | −2.16% |
| react-starter-kit | PATCH profile invalid | interpreter | 6,632,334 | −0.16% | 6,541,656 | −1.29% |
| react-starter-kit | PATCH profile invalid | YJIT | 4,030,603 | −0.25% | 3,958,817 | −1.66% |
| hackatime | PATCH username invalid | interpreter | 38,759,270 | −0.03% | 38,517,741 | −0.61% |
| hackatime | PATCH username invalid | YJIT | not JIT-flat, no claim | | | (+0.41%) |

Objects per request ([alloc-4010.txt](requests/alloc-4010.txt)): blog −188 / −191 (interpreter / YJIT),
redprints-cfp −203 / −205, hackatime −59 / −57, pingcrm −33 / −43, react-starter-kit −19 / −17; A/A at most 4.9; SQL
unchanged.

### Requests: ZJIT on Ruby master

Wall time with GC on, the census harness's `wall` mode, run serially and pinned to core 3 with nothing else running
([run_zjit_wall.sh](requests/run_zjit_wall.sh), [zjit_wall_lane.sh](requests/zjit_wall_lane.sh),
[zjit_wall.rb](requests/zjit_wall.rb); raw [zjit-wall-gc-on.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/error_messages/requests/zjit-wall-gc-on.tar.xz)). Each run is a
fresh process, 20 rounds per app in rotating order, the 10th-percentile window per process, and every process passed
the JIT-flat gate ([zjit-wall-gc-on.txt](requests/zjit-wall-gc-on.txt)):

| app | main ms/req | branch ms/req | change [95%] | A/A [95%] |
| --- | ---: | ---: | --- | --- |
| redprints-cfp | 1.624 | 1.540 | −5.0% [−5.9%, −3.2%] | +0.5% [−1.9%, +4.0%] |
| react-starter-kit | 1.175 | 1.185 | +0.8% [−0.8%, +2.5%] | −1.0% [−1.7%, +0.8%] |
| blog | 1.708 | 1.746 | +3.2% [+0.5%, +5.1%] | −1.1% [−2.0%, +0.6%] |

blog's +3.2% is GC phase, not a cost of the change. Its timed windows spend 0.117 ms of GC per request on main and
0.83 ms on the branch, in both the serial run and the earlier parallel one. The harness's window loop, copied with
GC.stat around it ([gc_windows.rb](requests/gc_windows.rb)), shows why. Main's 20 timed windows run no GC (its
malloc counter grows by 19.3 MB without reaching the limit). The branch allocates less malloc memory per request, so
its malloc-triggered minor GC comes at a different request count, here in the second timed window: one minor GC
(40.6 ms), then lazy sweeping in the next windows (5–10 ms each). Over 500 requests outside that schedule, GC per request is the same on both
(0.110 vs 0.108 ms, [gc_probe.rb](requests/gc_probe.rb)), and the branch allocates 199 fewer objects per request. A
GC-on wall loss would count only from a cohort whose GC placement doesn't depend on the schedule (DECISIONS: wall
time with GC needs its own GC-on cohort), so blog's row isn't counted either way.

Callgrind with GC off in the window, `script/cpu-census --modes zjit --only` on the censusbz copies (set up on master
with F1's overlays, [setup_master.sh](requests/setup_master.sh); [run_zjit_cpu.sh](requests/run_zjit_cpu.sh), raw
[cpu-census-em1-zjit.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/error_messages/requests/cpu-census-em1-zjit.tar.xz), [table](requests/cpu-zjit-master-table.md)).
pingcrm and hackatime are missing from the master corpus because their databases were already taken by the 4.0.10
copies on this orb's shared PostgreSQL:

| app | workload | main Ir | A/A | branch Ir | change |
| --- | --- | ---: | ---: | ---: | ---: |
| redprints-cfp | POST proposal invalid | 6,967,409 | −0.15% | 6,191,009 | −11.08% |
| react-starter-kit | PATCH profile invalid | 4,317,369 | −0.23% | 4,238,949 | −1.70% |
| blog | POST article invalid (422) | not JIT-flat, no claim (A/A +10.5%) | | | (−11.1%) |

### Not counted

* [zjit-cg-whole-mix-not-counted.txt](requests/zjit-cg-whole-mix-not-counted.txt): `script/census run --callgrind`
  ignores `--only`, so the windows covered the whole workload mix, and every window failed the JIT-flat gate.
* [zjit-wall-noisy-not-counted.txt](requests/zjit-wall-noisy-not-counted.txt): request wall time under ZJIT, three
  apps in parallel lanes while both Callgrind micro runs used other cores. blog's A/A interval excluded 0, so the
  cohort is noisy. Kept as raw data and rerun serially below.
