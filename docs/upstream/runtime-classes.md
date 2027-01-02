# Classes made per request, and what they cost under the JITs

**LOO1 was rejected in review on 2026-12-30:** a conflicting `scrub!` makes it return unsanitized markup ([probe](../../bench/upstream/runtime_classes/loofah_conflict.rb)).
[RHS1](#rhs1-the-string-path-without-decorators) replaces it: rails-html-sanitizer can skip the decorators by itself. A comment then takes
48% to 58% fewer instructions, but only Campfire moved, under ZJIT and in one of two rounds. It is held.

**Warm Rails apps don't keep invalidating compiled code. They make singleton classes, and three gems make most of
them.** http_accept_language costs rubygems.org 23% of its time under ZJIT, as it does Mastodon and Loomio.
active_model_serializers costs Mastodon's heavy API pages 10% to 15% under YJIT and 6% to 10% under ZJIT. Loofah extends every node it sanitizes.
Without that, Campfire's bot message list takes 5% to 13% less time and Writebook's book page 6% to 8%.

**AMS1 should be dropped (2027-01-02):** the version without a cost for other serializers can recurse until `SystemStackError`, and the version without that crash makes
every serializer without a `scope_name` 9% to 13% dearer ([details](#second-rework-and-why-it-stops)).

Three branches are built, local and held: [AMS1](../../bench/upstream/pr-queue/items/AMS1.md),
[LOO1](../../bench/upstream/pr-queue/items/LOO1.md) and [RHS1](../../bench/upstream/pr-queue/items/RHS1.md). None is fully exact, and the review says so: each narrows what
the gem allows today, so its maintainer has to want the change. Nothing was pushed or posted.

This follows [ZSC1](zjit-singleton-class.md), which found the http_accept_language cost, and looks for its relatives.

## What happens per request

An instrumented Ruby 4.1.0 (`149c31e378`) logged each singleton class, class allocation, method, constant and
refinement cache clear, new shape variation and JIT invalidation with its Ruby frames. Seventeen census apps on Rails main
`71e53a6a1e` ran 20 operations per workload after 50 warmup calls, in the interpreter, YJIT and ZJIT. Counts per operation, averaged
over each app's workloads, are the same in all three modes:

| App | Singleton classes | Classes allocated | Method cache clears | Main source |
| --- | ---: | ---: | ---: | --- |
| Mastodon | 69.3 | 74.7 | 63.9 | active_model_serializers, kt-paperclip |
| Discourse | 30.2 | 48.5 | 23.6 | Loofah, OpenStruct |
| Loomio | 9.9 | 13.7 | 6.6 | its fork of active_model_serializers, Loofah |
| Campfire | 8.8 | 19.4 | 0 | Loofah, Active Record `extending` |
| Writebook | 6.0 | 12.0 | 0 | Loofah |
| rubygems.org | 5.3 | 11.5 | 0.8 | Loofah, http_accept_language |
| Hackatime | 4.7 | 9.3 | 0 | Loofah |
| Fizzy | 3.1 | 6.5 | 0 | Loofah, Active Record `extending` |
| CASA | 1.5 | 3.3 | 3.6 | filterrific |
| Lago | 0.5 | 6.6 | 5.5 | Kaminari 1.2.2 |

Blog, Lobsters, Redprints, PingCRM, Sure, React starter and Thinkroom make almost none.

**Invalidations settle.** After warmup ZJIT patched code at most 0.01 times per operation in any app. YJIT dropped 1.1 blocks
per operation in CASA (filterrific) and none elsewhere. No refinement or constant cache was cleared. One class ran out of shape variations: Campfire's view class, 0.22 times per operation. ZJIT still compiled 36 to 131
methods over 50 rounds of the timing runs in Mastodon and Discourse, so those windows are not fully flat.

This doesn't contradict ZSC1. A singleton class on a `Hash` costs side exits in code that ZJIT can no longer
recompile, which doesn't count as an invalidation. A singleton class on any other object costs the class itself, and
every call site that sees the object misses its inline cache. That hurts the interpreter and YJIT too.

## Ranked by whole-request cost

Each cell ran two base and two patched processes of one app on one core, one operation at a time in shuffled order, 50
rounds, after 200 warmup calls (30 in the interpreter). Change is the median ratio with a 95% bootstrap interval over rounds. A/A compares the two
base processes. The interval doesn't cover differences between processes, which reached 6%, so the main cells were
repeated with fresh processes, and "first / second" gives both.

| Source | Who runs it | Cost of the whole request | Fix | Taken? |
| --- | --- | --- | --- | --- |
| http_accept_language 2.1.1, singleton method on the Rack env | Mastodon, Loomio, rubygems.org; 29.9M downloads | rubygems.org, ZJIT: −24.2% / −23.0% without it (A/A −2.1% / −0.2%). YJIT: no change outside A/A | no exact gem fix: `env.http_accept_language` is documented. An app can delete the middleware | open gem PR 80 adds an opt-out; ZJIT side is ZSC1 |
| active_model_serializers 0.10, singleton method per serializer | Mastodon; 145M downloads, 107M of them 0.10 | public timeline: YJIT −15.1% / −12.5%, ZJIT −7.3% / −7.4%, interpreter −7.4% / −6.3% | AMS1, near exact | no PR or issue found |
| Loofah, `extend` per node and node set | 8 of 17 apps; 799M downloads | Campfire mix: ZJIT −2.1% to −4.2% in four runs, YJIT −1.4% to −3.4%; its bot message list −5% to −13%. Discourse's `ProcessPost` −2.5% to −4.3%. Nothing outside the noise in Loomio, Hackatime, Fizzy and the Discourse mix | LOO1, rejected; RHS1 covers only calls through rails-html-sanitizer | no PR for the cost; #293 pulls the other way |
| Discourse's `TopicPoster`, an OpenStruct with one member not declared | Discourse | `latest.json`, ZJIT −5.6% (A/A +0.1%), crawler page −5.0% | one word in the app | a Discourse developer's PR 41396, closed by the stale bot on 2026-09-04 |
| kt-paperclip 8.0.1, `extend` per attachment | Mastodon; 28.5M | mix, ZJIT −1.5% (A/A −0.5%, patched pair −1.2%): not clearly outside the noise | not small: the module depends on each attachment's options | PR 90, closed unmerged in 2023 |
| filterrific 5.2.7, `attr_accessor` on a shared class per instance | CASA; 2.0M | mix −0.5% ZJIT, −0.8% YJIT, inside A/A | small | nothing found |

### AMS1 on Mastodon

**Reworked on 2027-01-01, and not to be opened: see [below](#second-rework-and-why-it-stops).** This section describes `beb8d5ee`; the patch file now holds `64c45e71`. A serializer class gets a private module prepended the first time it is built with a
`scope_name`. The module looks the name up on each instance, so no instance needs a singleton class. The
[patch](../../bench/upstream/runtime_classes/ams.patch) replaces the first version, which answered the name in `method_missing` on every
serializer, made serializers without a `scope_name` 9% to 10% dearer and let `serializer.extend` override the scope.

Wall time per page, two cohorts of fresh processes with 60 rounds each, A/A in brackets:

| Page | YJIT | ZJIT | Interpreter |
| --- | --- | --- | --- |
| public timeline | −15.1% (−4.3%), −12.5% (+0.5%) | −7.3% (+5.2%), −7.4% (−0.6%) | −7.4% (+0.7%), −6.3% (−1.7%) |
| notifications | −9.8% (+2.4%), −12.8% (−0.6%) | −9.9% (+1.0%), −7.9% (−3.0%) | −6.3% (+0.3%), −5.7% (−1.9%) |
| account statuses | −10.6% (−2.4%), −10.3% (−2.0%) | −6.0% (+0.3%), −6.7% (−2.3%) | −6.9% (+1.6%), −5.4% (−1.1%) |
| all 14 operations | −5.9% (−1.2%), −4.5% (−0.7%) | −3.4% (+1.4%), −2.8% (−0.3%) | −3.0% (+2.2%), −1.6% (−1.7%) |

In the interpreter the mix is not clear of the A/A; the three pages are. The JIT windows were not flat: each process
compiled 9 to 16 more methods under YJIT and 40 to 50 under ZJIT while it was measured. `LinkCrawlWorker` looked 2% to 9% slower in all six
cells. With the two versions swapped the second slot was still the slower one (+11%), now running the unchanged gem, so
that is the harness. The three pages changed sign, as they should (+5.6% to +6.8%).

Callgrind instructions to build and serialize one small serializer, every JIT window flat:

| Case | 4.1.0 interpreter | 4.1.0 YJIT | 4.1.0 ZJIT | 4.0.10 interpreter | 4.0.10 YJIT |
| --- | ---: | ---: | ---: | ---: | ---: |
| scope not read | −28.0% | −46.6% | −47.6% | −24.4% | −44.9% |
| scope read once | −29.6% | −47.8% | −48.1% | −25.2% | −45.4% |
| no `scope_name` | +0.3% | no change, see below | within A/A | +0.3% | +0.4% |
| no `scope_name`, class also used with one | **+10.7%** | **+12.8%** | **+8.9%** | **+11.0%** | **+12.1%** |

The A/A is at most 0.4%, except in the two scoped YJIT cells on 4.1.0 (2.1% and 2.4%) and one ZJIT cell (0.9%).

**The last row is a real cost, on 4.0.10 too.** Once a class has been built with a `scope_name`, `respond_to?` asks the
module's `respond_to_missing?` for each attribute the serializer doesn't define. That hits a class used both in
controllers and, without a `scope_name`, elsewhere, and every subclass of a class built with one: +10.9% in the interpreter, +12.6%
under YJIT and +9.2% under ZJIT on 4.1.0, +10.8% and +11.7% on 4.0.10 (A/A at most 0.2%). Other classes don't pay it.

The YJIT cell without a `scope_name` read +4.3% in the main run. That is not the change: processes land on about 41,700
or about 43,600 instructions, with or without it. Eight repeats left it open, because 5 of 7 patched processes with the normal warm-up were on the
higher level against 3 of 14 unpatched. So 24 more runs followed, half of them with the unchanged gem at a path of the same length as
a control: 0 of 12 patched processes were high and 9 of 60 unpatched. In all, 5 of 19 against 12 of 74. In the one pair
of dumps compared, `malloc` internals account for the difference.

What was tried instead:

* **A method per serializer class and scope name**, the direction #1661 left: instances without that name then list it in
  `method`, `defined?` and `public_methods`, and hiding it needs a `respond_to?` override that runs for every attribute.
* **A cached anonymous subclass per class and name**: the fastest, but `instance_of?`, `subclasses` and `inspect` change.
* **One cached module per name, passed to `extend`**: still a singleton class per instance, and only 18% faster under YJIT.

**No design without a singleton class per instance keeps the scope ahead of everything.** Ruby looks in an instance's
singleton class before its ordinary class, and some ways of adding to it call no Ruby method that could step in. The patch covers
`extend` before, during and after `initialize`. These can still override the scope: a module included through the
singleton class, `Kernel#extend` called unbound or by an own `extend` without `super`, a singleton `method_missing` defined before `super`,
and a serializer class changed while an instance is alive. With `if: :current_user` each can show an attribute the scope hides. We found no app that does
this to a serializer: none of the serializers in the app copies here, Mastodon's 144 files included, overrides
`respond_to?` or `method_missing` or extends an instance. The GitHub code searches were few. `Marshal.dump` of a serializer with a `scope_name`
used to raise and now works.

**The probes of that day found no difference in ordinary code, and missed five.** 26 class features, alone and in ordered pairs, on one class and across parent and child,
give 7,654 identical rows on Ruby 4.1.0 and 2.7 (the script had no late changes, copies, arguments or aliases then); the 288-row probe matches too. The gem's 19 CI
cells pass with and without the change on `beb8d5ee`. Counts and timings ran on `3490a3b2`, and the subclass counts on `31bfc3f0`; the library code differs by one
comment line.

Astra and Opus approve the code. Neon had asked for changes on `c2354793`, which were adopted, and gave no verdict after that: Gemini refused
twice, so Opus took its place. Opus found that the PR text misread #1661 and left out the cost for subclasses.
The `respond_to?` check has a test now, which fails without it on Ruby 2.4 and 2.7 only.

### Second rework, and why it stops

On 2027-01-02 a review of `beb8d5ee` found four differences, all reproduced: a module with `method_missing` prepended to the class after first use wins over the
scope for new instances, `dup` keeps the scope, the scope method takes arguments, and a name that only responds to `to_str` raises. Head `64c45e71` fixes them. Each
build checks that the module is still first in the class's ancestors and that `respond_to?` is Kernel's, and `initialize_dup` clears the name.

**Opus then found a crash that `beb8d5ee` has too.** `alias_method` on `method_missing` or `respond_to_missing?`, in a class already built with a `scope_name` or in a
subclass loaded later, captures the prepended method. Its `super` leads back to the override, so the next unknown name ends in `SystemStackError`; the unchanged gem answers
correctly ([script](../../bench/upstream/runtime_classes/ams_alias_probe.rb)). A prepended module can't avoid that. The head also fails the gem's RuboCop in all 19 CI cells.

Opus's alternative includes the module in `ActiveModel::Serializer` once ([patch](../../bench/upstream/runtime_classes/ams_included.patch)). Classes stay unchanged at run time, and the
crash is gone. But every serializer without a `scope_name` then pays. Callgrind instructions, one serializer:

| Case | 4.1.0 interpreter | 4.1.0 YJIT | 4.1.0 ZJIT | 4.0.10 interpreter | 4.0.10 YJIT |
| --- | ---: | ---: | ---: | ---: | ---: |
| `64c45e71`, scope not read | −24.4% | −42.7% | −44.9% | −20.1% | −41.1% |
| `64c45e71`, scope read once | −26.4% | −43.9% | −45.8% | −21.4% | −41.8% |
| `64c45e71`, no `scope_name` | +0.1% | within A/A | −0.1% | +0.4% | within A/A |
| `64c45e71`, none, class also used with one | +10.8% | +10.1% (A/A 4.3%) | +9.3% | +11.2% | +9.7% |
| `64c45e71`, none, parent class used with one | +11.0% | +12.0% | +9.1% | +11.0% | +11.9% |
| included module, scope not read | −25.2% | −43.9% | −43.8% | −21.2% | −43.0% |
| included module, scope read once | −26.9% | −44.3% | −46.4% | −22.2% | −43.3% |
| included module, no `scope_name` | **+11.8%** | **+8.6%** (Opus: +12.6%) | **+6.8%** (A/A 4.3%) | **+11.7%** | **+8.9%** |

The A/A is at most 0.9%, except in four 4.1.0 cells without a `scope_name`: 4.6%, 4.3% and 2.3% for `64c45e71` under YJIT, and 4.3% for the included module under ZJIT. Processes land on two levels there, as described above.

The extended script gives 23,236 rows, with late changes, copies, arguments and aliases. The included module matches the unchanged gem on all of them on Ruby 2.4, 2.7 and 4.1; `64c45e71` differs in 248 on 4.1, all with an alias.
Before Ruby 3.0 `64c45e71` can also ignore the `method_missing` of a module included in a class after use, as plain Ruby does with any prepended one.
Both versions still lose the scope to `def serializer.method_missing`, and the included one also passes arguments to an overridden `scope` and rejects a name that only responds to `to_str`.

**Recommendation: drop AMS1.** The prepended module can't be made safe. The included one brings back the cost that the rework was meant to remove, on 4.0.10 too. Each round of review found new differences.
Astra gave no verdict on `64c45e71`, because OpenAI's checks refused the run. Opus asks for changes and would open only the included version, if its cost is accepted.

Every run was checked for the library it loaded. The count runs and Mastodon timings of 2027-01-01 used the right trees, and the 7,654 rows came out the same with each tree's own Gemfile. Mastodon was not timed again.

### LOO1

| App, operation | Mode | Change, one figure per run | A/A of the same runs |
| --- | --- | --- | --- |
| Campfire, mix | ZJIT | −3.5% / −4.0% / −2.1% / −4.2% | +0.3% / +0.9% / −5.6% / +0.7% |
| | YJIT | −3.4% / −1.5% / −2.3% / −1.4% | 0.0% / −1.4% / +0.6% / +1.4% |
| | interpreter | −0.2% | −1.1% |
| Campfire, `GET bot messages.json` | ZJIT | −10.8% / −9.3% / −8.1% / −12.9% | 0.0% / +2.2% / −2.9% / −0.1% |
| | YJIT | −8.1% / −6.8% / −8.2% / −5.0% | +1.8% / −0.4% / +0.7% / 0.0% |
| | interpreter | −4.4% | −0.6% |
| Writebook, `GET book` | ZJIT | −6.2% / −7.9% | +0.5% / +1.0% |
| Writebook, mix | ZJIT | −2.3% / −1.2% | +2.9% / +0.4% |
| Discourse, `ProcessPost` | ZJIT, YJIT, interpreter | −2.5%, −3.4%, −4.3% | −0.2%, −1.1%, +1.6% |
| rubygems.org, mix | ZJIT, YJIT | +0.6%, −2.2% | −1.4%, +1.2% |

The first two Campfire runs and the Discourse and rubygems.org runs used the first head, `25dba37`. The others used
`271e10a5bb`, which only moves the two `include` lines to another file.

**Campfire's list gains because it misses its cache after each write.** The list shows 40 messages. Any message write makes the next request
render all of them again and extend 240 nodes; a repeated read extends none. The timing runs shuffle reads and writes,
so they see it. The event logs and Callgrind repeat one operation, so they show 0 there. Writebook's book page probably
behaves the same way; that wasn't checked.

Callgrind in the interpreter (first head): Discourse's `ProcessPost` −13.95% instructions (A/A 0.27%) and −29% objects,
its `latest` and `search` pages unchanged, Campfire's message POST −1.27% (A/A 0.08%) and PATCH −1.40% (A/A 0.03%).

Per call, with every JIT window flat and A/A at most 0.35%:

| Call | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: |
| `:prune` a comment of three paragraphs | −57.3% | −66.7% | −67.1% |
| `:prune` one line | −55.8% | −66.1% | −66.8% |
| `text` of the comment | −37.6% | −43.9% | −44.7% |

The fix includes Loofah's two modules in `Nokogiri::XML::Node` and `NodeSet` once. 404 generated inputs over HTML4 and
HTML5, fragments and documents and every scrubber give identical output, and rails-html-sanitizer's 456 tests pass
against it. Two things stand against it:

* **Plain Nokogiri nodes gain `scrub!`.** The maintainer's own open PR
  [#293](https://github.com/flavorjones/loofah/pull/293) tests that they don't have it. He may not want this at any speed.
* **A competing `scrub!` patched into Nokogiri would win over Loofah's**, so sanitizing could do nothing. Astra
  reproduced it and found no gem that does this. An app that registers its own Nokogiri decorators on a Loofah
  document can also see them applied in another order. Its verdict on the first head was "changes" for these reasons.

### RHS1, the string path without decorators

`sanitize` takes a string and returns one, so rails-html-sanitizer can drop Loofah's decorators from its private document
without a change in Loofah. The local branch does that when the scrubber is exactly one of the gem's three, has no
singleton methods, no step of the sanitizer is overridden outside the gem, and nothing was registered next to Loofah's decorators. Everything
else keeps today's path. It adds 26 library lines ([patch](../../bench/upstream/runtime_classes/sanitizer.patch)).

Callgrind instructions per call, A/A at most 0.17%, JIT windows flat:

| Call | Interpreter | YJIT | ZJIT | Objects, interpreter |
| --- | ---: | ---: | ---: | ---: |
| `sanitize` a comment of three blocks | −48.0% | −57.9% | −58.4% | 749 → 291 |
| `sanitize` one line | −34.1% | −43.6% | −44.5% | 233 → 130 |
| `strip_tags` on the comment | −54.4% | −64.3% | −63.8% | 1,057 → 369 |
| `sanitize` plain text | −15.0% | −21.2% | −22.6% | 121 → 88 |
| the comment with a custom scrubber | +1.3% | +1.3% | +1.3% | 767 → 778 |

Wall time of whole requests, with the harness above. The quiet round had 200 rounds, the loaded one 50, partly beside Callgrind:

| Operation | Mode | Change | A/A |
| --- | --- | --- | --- |
| Campfire bot message list, quiet | ZJIT | **−5.3%** [−6.7, −4.2] | −1.1% [−3.7, +0.6] |
| | YJIT | −3.2% [−4.5, −1.9] | −0.3% [−1.3, +1.2] |
| | interpreter | −2.7% [−3.6, −1.9] | −3.2% [−4.4, −2.0] |
| Campfire `PATCH message`, quiet | ZJIT, YJIT, interpreter | −3.7% [−5.1, −2.3], −2.6%, −1.0% | +0.3% [−2.3, +2.2], +1.5%, −2.3% |
| Campfire mix, quiet | ZJIT, YJIT, interpreter | −2.2%, −2.6%, −1.3% | −1.6%, +0.5%, −2.3% |
| Campfire bot message list, loaded | ZJIT, YJIT, interpreter | −2.2% [−6.5, +1.3], −0.9%, −1.2% | +1.9%, −0.4%, +4.5% |
| Writebook `GET book` | ZJIT, YJIT, interpreter | +0.6%, −0.3%, −0.4% | −0.4%, −2.4%, −0.1% |
| Discourse `ProcessPost` | ZJIT, YJIT, interpreter | −1.1%, +0.4%, −1.2% | −0.7%, +0.3%, −0.2% |

**Only Campfire's message list and `PATCH message` stand out, under ZJIT and in the quiet round.** The loaded round's
intervals are wider and include zero for both. Under YJIT, operations that don't sanitize
(room, sidebar, search) also moved 2.1% to 2.7%, and the two patched processes differ by 2.6%, so its −3.2% isn't clear of process
differences. Campfire's test messages are plain text with one node each, the case that gains least.

The other two apps mostly miss the path. Writebook passes page bodies through its own `PermitScrubber` subclass, which
keeps the decorators. None of the Discourse operations measured calls this gem; Discourse uses Loofah directly. That
cell is a null control.

**Output matches base** in 1,062,696 rows: generated markup and the suites' own strings, for built-in and custom
scrubbers, run plain and with five kinds of patched process ([probe](../../bench/upstream/runtime_classes/sanitizer_probe.rb)). The one line that differs counts calls into a patched
`ScrubBehavior`. The differences that remain need code that patches internals:

* An app's patch of `Loofah::ScrubBehavior` is skipped silently.
* A decorator that replaces Loofah's, or is registered for `Nokogiri::XML::Element`, is skipped silently.
* Patches of this gem's scrubbers or steps, or of `Loofah::HTML5::Scrub.scrub_attributes`, that call `scrub!` on nodes raise `NoMethodError`. If
  Nokogiri also has a competing `scrub!`, that one runs instead and the call sanitizes nothing.
* An app module named under `Rails::HTML::Concern::` that overrides a step raises the same way.

**The two Opus reviews split.** The one on output safety approves the head. The one on shape asks for changes: it rates
the singleton check L3, and DECISIONS doesn't open L3. Its [shorter version](../../bench/upstream/runtime_classes/sanitizer_short.patch) drops the singleton and decorator checks, adds 22 lines and is L2. It
gives up more: a scrubber with singleton methods that call `scrub!` raises, and an app's own decorator is skipped silently.
That reviewer would propose it only if apps show an effect. Astra gave no verdict, because OpenAI's checks refused the
request, so the review by the other model is still open.

## Gem fix or ZJIT fix

Only http_accept_language is a ZJIT problem: under YJIT it costs nothing measurable. The ZSC1 prototype addresses it for
every gem at once. The other sources cost the interpreter and YJIT as well, because each object really has its own
class. Only the gem can stop making them.

rubygems.org turns YJIT on, so it doesn't pay the 23% today. If it moves to ZJIT, deleting the middleware is
exact there: its one use goes through the controller helper, which builds the parser itself when the middleware is
missing.

## Ruled out

* **Kaminari** made a new module on every `page` call, which clears method caches (Lago, 5.5 per operation). Kaminari
  1.3.0 fixed it. Lago locks 1.2.2.
* **Active Record `extending`** and association extensions make one to three singleton classes per operation in six
  apps. It looked too small in a rough check without an A/A, so it has no price here. Avoiding it needs a cached class per
  set of modules, which is not small.
* **Campfire's shape overflow** is 0.22 events per operation. Its cost was not measured.
* **Builder**, `Struct.new`, `Class.new` and refinements: 2,820 static hits in the installed gems and Rails, but none of
  these shows up per request in the event logs.

## Not measured

* Docuseal, whose copy failed to set up, and the apps that don't install on Ruby 4.1.0, such as Chatwoot.
* Loofah's and the serializers' cost on Ruby master, wall time on an a1.xxlarge orb, and benchmark-ips tables. All of them
  are needed before a PR body can quote a time.
* Whole-request instructions for AMS1's reworked head, and for LOO1 under ZJIT. Campfire's YJIT Callgrind windows
  were still compiling and mostly inside A/A, so they are not reported.
* Other Ruby and Rails versions, and JRuby and TruffleRuby, which Loofah's CI covers.
* For RHS1: the suite on Ruby 3.2 to 3.4, ruby-head, JRuby, TruffleRuby and Nokogiri 1.19.7, whole-request instructions, and any app
  whose rich text goes through the built-in scrubbers.
* For AMS1: ruby-head, JRuby and TruffleRuby, and Mastodon's pages on `64c45e71` and the included version.
* Writebook's first timing cell. Its four processes shared one Redis cache of rendered pages, so it is dropped; the two reported
  cells had a cache per process. Campfire keeps its fragments in the process, so its cells were never affected.

## Reproduce

[Scripts](../../bench/upstream/runtime_classes): `events.patch` applies to Ruby 4.1.0; `events.sh` logs, `rank_events.rb`
ranks; `time_ab.rb` runs one timing cell; `pricing/` holds the stand-in patches for the sources without a branch;
`ams_probe.rb`, `ams_edge_probe.rb`, `ams_dispatch_probe.rb`, `ams_alias_probe.rb`, `ams_fuzz.rb`, `loofah_probe.rb` and `sanitizer_probe.rb` compare two checkouts.
`ams_matrix.sh` runs the serializers' CI matrix in Docker, and `ams_body.rb` and `ams_subclass_body.rb` hold the cases for `script/upstream-bench`. App copies come from `script/census setup`.

Raw runs of 2026-12-30: [events](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/events-20261230.tar.xz), [timing](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/timing-20261230.tar.xz),
[Callgrind](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/callgrind-20261230.tar.xz) and [per call](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/percall-20261230.tar.xz), and [RHS1](https://github.com/thomasklemm/lowrail-data/blob/3aedf782b498c2befeec31e66ff303e07869b58e/bench/upstream/runtime_classes/sanitizer-20261230.tar.xz). Home paths are shortened in them.
Raw runs of AMS1's second rework: [counts, matrix and rows](https://github.com/thomasklemm/lowrail-data/blob/dba229ab9d9a243e4fd591294b70c6f9cc85cf7c/bench/upstream/runtime_classes/ams1-round2-20270102.tar.xz). Of the first: [subclass counts, final matrix and feature pairs](https://github.com/thomasklemm/lowrail-data/blob/4050c3e5880482c8021bb953282f383f0d99e275/bench/upstream/runtime_classes/ams1-final-20270102.tar.xz) and [timing, per call, matrix and probes](https://github.com/thomasklemm/lowrail-data/blob/9f46353f6bedd5cdcc7434b40f028b9126deb91e/bench/upstream/runtime_classes/ams1-rework-20270101.tar.xz).
