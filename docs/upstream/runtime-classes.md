# Classes made per request, and what they cost under the JITs

**LOO1 was rejected in review on 2026-12-30:** a conflicting `scrub!` makes it return unsanitized markup ([probe](../../bench/upstream/runtime_classes/loofah_conflict.rb)).
[RHS1](#rhs1-the-string-path-without-decorators) replaces it: rails-html-sanitizer can skip the decorators by itself. A comment then takes
48% to 58% fewer instructions, but only Campfire moved, under ZJIT and in one of two rounds. It is held.

**Warm Rails apps don't keep invalidating compiled code. They make singleton classes, and three gems make most of
them.** http_accept_language costs rubygems.org 23% of its time under ZJIT, as it does Mastodon and Loomio.
active_model_serializers costs Mastodon's heavy API pages 5% to 13% under both JITs. Loofah extends every node it sanitizes.
Without that, Campfire's bot message list takes 5% to 13% less time and Writebook's book page 6% to 8%.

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
| active_model_serializers 0.10, singleton method per serializer | Mastodon; 145M downloads, 107M of them 0.10 | public timeline: YJIT −11.3% / −13.5%, ZJIT −8.3% / −8.7%, interpreter −6.4% | AMS1, near exact | no PR or issue found |
| Loofah, `extend` per node and node set | 8 of 17 apps; 799M downloads | Campfire mix: ZJIT −2.1% to −4.2% in four runs, YJIT −1.4% to −3.4%; its bot message list −5% to −13%. Discourse's `ProcessPost` −2.5% to −4.3%. Nothing outside the noise in Loomio, Hackatime, Fizzy and the Discourse mix | LOO1, rejected; RHS1 covers only calls through rails-html-sanitizer | no PR for the cost; #293 pulls the other way |
| Discourse's `TopicPoster`, an OpenStruct with one member not declared | Discourse | `latest.json`, ZJIT −5.6% (A/A +0.1%), crawler page −5.0% | one word in the app | a Discourse developer's PR 41396, closed by the stale bot on 2026-09-04 |
| kt-paperclip 8.0.1, `extend` per attachment | Mastodon; 28.5M | mix, ZJIT −1.5% (A/A −0.5%, patched pair −1.2%): not clearly outside the noise | not small: the module depends on each attachment's options | PR 90, closed unmerged in 2023 |
| filterrific 5.2.7, `attr_accessor` on a shared class per instance | CASA; 2.0M | mix −0.5% ZJIT, −0.8% YJIT, inside A/A | small | nothing found |

### AMS1 on Mastodon

| Page | Serializers with a singleton class | YJIT, first / second | ZJIT, first / second | Interpreter |
| --- | ---: | ---: | ---: | ---: |
| public timeline | 360 | −11.3% / −13.5% | −8.3% / −8.7% | −6.4% |
| notifications | 270 | −11.0% / −12.7% | −7.1% / −8.8% | −6.8% |
| account statuses | 180 | −7.0% / −11.1% | −7.1% / −5.0% | −4.9% |
| status context | 16 | −1.3% / −4.4% | −1.1% / −1.1% | −1.7% |
| all 14 operations | | −2.3% / −4.7% | −2.0% / −1.5% | −1.7% |
| A/A, all operations | | −1.0% / +0.4% | −0.2% / +0.5% | +1.3% |

The public timeline goes from 58.5 to 52.5 ms and from 62.3 to 53.9 ms under YJIT. The timings ran on the
first head, `16d55bbe`. The current one, `bfe662e4`, differs in a comment, the tests and the changelog.

Callgrind on the current head, interpreter, both arms run twice:

| Page | Instructions | A/A | Objects |
| --- | ---: | ---: | ---: |
| public timeline | −3.53% | 0.36% | −8.05% |
| notifications | −3.77% | 0.35% | −7.34% |
| account statuses | −3.42% | 0.30% | −7.51% |
| status context | −0.98% | 0.06% | −2.52% |

Instructions to build and serialize one small serializer, with every JIT window flat:

| Case | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: |
| scope not read | −28.1% | −44.6% | −47.5% |
| scope read once | −30.1% | −46.0% | −48.6% |
| no `scope_name` | **+10.3%** | **+10.0%** | **+9.0%** |

**A serializer without a `scope_name` gets slower**, by 3,700 to 6,600 instructions for six attributes (A/A at most 4.6%).
From the code, the cause is that `respond_to?` now has a `respond_to_missing?` to ask for each attribute the serializer
doesn't define. Dropping its `super` call didn't fix it (+6.9%, +12.1%, +8.9%). Controllers pass a `scope_name` by
default, so this mostly hits serializers used outside them.

The fix answers the scope name in `method_missing` instead of defining it on each instance. Astra's verdict on the first
head was "changes". It ran 90 cases on both versions and found a real difference: a module extended onto a serializer
**after** it was built now wins over the controller's scope, where today the scope wins. With an attribute guarded by
`if: :current_user`, that can show an attribute the scope would hide. No serializer in Mastodon does this, and we
know no app that does. No singleton-free version keeps that order. The maintainers would have to accept it.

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
* Whole-request instructions for AMS1 under YJIT and ZJIT, and for LOO1 under ZJIT. Campfire's YJIT Callgrind windows
  were still compiling and mostly inside A/A, so they are not reported.
* Other Ruby and Rails versions, and JRuby and TruffleRuby, which Loofah's CI covers.
* For RHS1: the suite on Ruby 3.2 to 3.4, ruby-head, JRuby, TruffleRuby and Nokogiri 1.19.7, whole-request instructions, and any app
  whose rich text goes through the built-in scrubbers.
* A review of AMS1's current head. Astra reviewed the first one.
* Writebook's first timing cell. Its four processes shared one Redis cache of rendered pages, so it is dropped; the two reported
  cells had a cache per process. Campfire keeps its fragments in the process, so its cells were never affected.

## Reproduce

[Scripts](../../bench/upstream/runtime_classes): `events.patch` applies to Ruby 4.1.0; `events.sh` logs, `rank_events.rb`
ranks; `time_ab.rb` runs one timing cell; `pricing/` holds the stand-in patches for the sources without a branch;
`ams_probe.rb`, `loofah_probe.rb` and `sanitizer_probe.rb` compare two checkouts. App copies come from `script/census setup`.

Raw runs of 2026-12-30: [events](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/events-20261230.tar.xz), [timing](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/timing-20261230.tar.xz),
[Callgrind](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/callgrind-20261230.tar.xz) and [per call](https://github.com/thomasklemm/lowrail-data/blob/6ec3bfcc1508f07962abdbff7b075d0082f00efb/bench/upstream/runtime_classes/percall-20261230.tar.xz), and [RHS1](https://github.com/thomasklemm/lowrail-data/blob/3aedf782b498c2befeec31e66ff303e07869b58e/bench/upstream/runtime_classes/sanitizer-20261230.tar.xz). Home paths are shortened in them.
