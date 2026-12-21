# RF2 shapes without the extra objects (2026-12-01, triage)

The coordinator asked to weigh RF2 instead of dropping it on object counts, and first to look for a shape without
the extra objects and without new public API. Triage on the a1-size orb, Ruby 4.0.9, Rails main `eeab6b0037`;
the full measurement runs on a1.xxlarge (see ../README.md).

## Why 0e133c23c1 allocates: every `**kwargs` parameter allocates

[kwargs_alloc.rb](../kwargs_alloc.rb), objects per call, Ruby 4.0.9 interpreter and YJIT (identical):

| Shape | Objects |
| --- | ---: |
| method with `**kw`, called without keywords | 1 |
| method with `**kw`, only declared keywords passed | 1 |
| method without `**kw` | 0 |
| named `**kw` forwarded to a `**kw` method | 2 |
| anonymous `**` forwarded to a `**kw` method | 2 |
| `...` forwarded to a `**kw` method | 1 |
| `...` forwarded to a method without `**kw` | 0 |
| declared keywords only, block forwarded with `&` | 0 |

`...` and anonymous `**` add nothing of their own, but the method at the end of the chain allocates for its
`**kwargs` parameter. Since `emit_event` and `notify` both take `**kwargs`, a shape with no extra objects on
unconsumed events cannot go through either: the handlers need a path without a keyword splat. Two iterator
details matter too: `Enumerable#each_with_index` and a `break` out of a block allocate one hidden object per call
(`Array#each`, `#each_index`, `#index`, `#any?` and `Integer#upto` don't).

## Shapes

All four share the plumbing: a private `StructuredEventSubscriber#emit_event_lazily(name, caller_depth: 1, &)`
for the three Action Controller handlers, which calls `EventReporter#notify_lazily(name, caller_depth,
filter_payload)` (`# :nodoc:`, no keyword splat); `notify` and `notify_lazily` share a private walk
(`consuming_subscribers`) and event builder (`emit_to`). No public API changes. Patches against `eeab6b0037`:

* **L** ([shape-L-c1424a200d.diff](../shape-L-c1424a200d.diff)): one walk, as in `notify` today; the recipients
  Array is allocated at the first filter match.
* **C** ([shape-C-d87af54564.diff](../shape-C-d87af54564.diff)): `emitting?`, then a filters-only pass that
  collects the recipients.
* **H** (`aeb8920cce`, superseded by H2): walk until the first consumer, remembering the first match's index;
  then collect from that index on without asking the consumer's filter again. Nothing is allocated before a
  consumer is found. Uses an `accepts?` helper.
* **H2** ([shape-H2-8721dc55a6.diff](../shape-H2-8721dc55a6.diff)): H with the filter checks inline.

Filters of subscribers that match but don't consume, before the consumer, are called twice in H and H2 (as in
main's `emitting?` + `notify`), once in L.

## Objects

| | main | 0e133c23c1 | L | C | H2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `GET /items/42`, logging as generated, per request | 274 | 273 | **271** | 275 | **271** |
| `GET /items/42`, `:fatal`, per request | 192 | 198 | 194 | **192** | **192** |
| unconsumed `read_fragment` notification (`:info`, fragment logging off) | 8 | 11 | 9 | **8** | **8** |
| direct `notify`, filter matches, nobody consumes | 6 | – | 6 | 6 | **5** |
| direct `notify`, no filter matches | 6 | – | **5** | **5** | **5** |

Request objects from `ab.rb`-style windows (GC off, 2,000 requests, Accept `*/*`), fragment from
[fragment_micro.rb](../fragment_micro.rb), direct `notify` from a two-subscriber reporter; the upstream-bench objects
cells (270 → 269 for 0e133c23c1) count the same requests with its own warm-up. H matches H2.

## Instructions (`GET /ok`, interpreter, Ruby 4.0.9, Callgrind, per request)

| Shape | logging as generated | `:fatal` |
| --- | ---: | ---: |
| 0e133c23c1 | −4.2% (A/A 0.00%) | −0.0% (A/A 0.03%) |
| L | −4.1% | not run here |
| C | −2.6% | not run here |
| H | −3.1% | +0.6% |
| H2 | −3.2% (A/A 0.08%) | +0.5% (A/A 0.02%) |

Single base and candidate cells except 0e133c23c1 and H2 (two base runs); base runs across all triage processes agreed
within 0.1% (`GET /ok` generated: 1,176,629 to 1,178,253). Raw: [shape-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/shapes-triage/shape-runs.tar.xz).

## Probe

[probe.rb](../probe.rb) on L, C, H and H2: the same classes as 0e133c23c1 (1,749 cases; 360 differ only in
filter and `consumes?` call counts, 48 in the `source:` of a reported filter error, 6 where a subscription changes
while the payload is built); C has one more, a log line's duration (0.0 vs 0.1 ms).

## Reading

No shape is free. L keeps the whole instruction gain and costs one object per event that some filter accepts but
nobody consumes (fragment events at the default config, request events at `:warn` and above), down from three.
H2 costs no objects anywhere but keeps about three quarters of the gain and adds about 0.5% instructions to an
unlogged request in the interpreter (the index walk), and its two-pass walk is the harder code to read. Both go to
the full run; L is on the preview branch (`thomasklemm/rf2-preview`) since it improves on 0e133c23c1 on every row.

## Uniform shape U and the preview stack (2026-12-01)

The coordinator asked for the uniform variant: every non-debug handler builds its payload through
`emit_event_lazily`. `emit_event` itself cannot become the lazy entry point without breaking it or keeping its
cost: it is documented with `**kwargs`, and any `**kwargs` parameter allocates on every call.

* **U** ([shape-U-087a3fa4de.diff](../shape-U-087a3fa4de.diff)): L plus the 27 remaining non-debug handlers
  (Active Job 13, Action Controller 6 and the CSRF helper, Active Storage 6, Action Dispatch 1, Rails 1). Against
  main: 8 files, +418/−324, most of it handler bodies indented by one level. Debug-only handlers (Action View
  renders, Active Record `sql`, Active Storage `service_exist`/`url`/`mirror`, Action Mailer, unpermitted
  parameters) keep `emit_debug_event`; `silenced?` skips them before they run.
* **Preview stack** on `thomasklemm/rf2-preview`, head `ce073be9bc`: (1) `a6906a432f` extract
  `consuming_subscribers`/`emit_to`, no behaviour change; (2) `05b74be967` `notify_lazily`, `emit_event_lazily`,
  recipients Array on demand, test; (3) `3211454c16` the three Action Controller handlers (tree = L); (4)
  `ce073be9bc` every other non-debug handler (tree = U). Each commit passes the event reporter, structured event
  and Action Pack log subscriber tests; the head passes the full Action Pack suite (4,552 runs).

Active Job, [rf2_job_info.rb](../rf2_job_info.rb) / [rf2_job_warn.rb](../rf2_job_warn.rb): one enqueue and one
execute of a serialized job, as a worker runs it, logger at `:info` or `:warn`. Ruby 4.0.9 interpreter, Callgrind
per operation over 500 after 1,000 warm-up, main twice as A/A, main against U ([job-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/shapes-triage/job-runs.tar.xz)):

| | `:info` Ir | A/A | `:info` objects | `:warn` Ir | A/A | `:warn` objects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| enqueue | 112,853 → 111,374 (−1.3%) | 0.04% | 66 → 65 | 89,034 → 82,338 (−7.5%) | 0.03% | 59 → 53 |
| execute | 308,461 → 305,196 (−1.1%) | 0.24% | 166 → 164 | 260,651 → 245,556 (−5.8%) | 0.23% | 152 → 138 |

At `:info` the job events are consumed, so U saves only the Hash of `emit_event`'s keyword splat per event; at
`:warn` nobody consumes them and the payloads (job class name, adapter name, ISO 8601 timestamp, arguments) are no
longer built. L leaves Active Job unchanged (same objects as main). One behaviour boundary U adds: an exception
raised while building an unconsumed payload no longer happens, since the payload isn't built.

### thermos-sol on ce073be9bc: changes; restacked as 3d33163260 (2026-12-01)

Review: [artifact](https://ampcode.com/artifacts/rf2-thermos-review-1cb68127-ebf4-4294-ab6a-fbaaff153dfb), receipts
[review/thermos-sol-ce073be9bc.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/review/thermos-sol-ce073be9bc.tar.xz). Must-fixes adopted: (1) `notify` and
`notify_lazily` resolve the caller location themselves from the caller's `caller_depth`, unchanged, and `emit_to`
takes the location (commit 1 had added 1 to a public argument: `caller_depth: -1` emitted instead of raising, a
`to_int` depth raised `NoMethodError`); lib code identical to [the reviewer's patch](../review/thermos-sol-fix.patch);
(2) all seven added comment lines removed, `# :nodoc:` instead; (3) commit 2 and 4 messages and the preview body
replaced with its text. Not adopted: the patch's two tests for a negative and a `to_int` `caller_depth`, which guard
contrived inputs on a line that now passes the argument to `caller_locations` exactly as main does; checked by hand
instead (depths 1, 2, 0, −1, `to_int`, 1.5 give the same label or error as main). New stack: `09a4c18117`,
`0ef2007c58`, `ff695e05d2`, `3d33163260` ([diff](../shape-U-stack-3d33163260.diff)); each commit passes the event
reporter, structured event, Active Job and Action Pack log subscriber tests, the head the full Action Pack suite
(4,552 runs); probe unchanged ([probe-diff](../review/probe-diff-3d33163260.txt)).

Reviewer's adverse-cost numbers (Ruby 4.0.10, A/A): a direct unconsumed `read_fragment` with one matching silent
sink costs +25.2% instructions in the interpreter (5,271 → 6,602) and +1.3% under YJIT, plus 1 Array; sweep over
1/7/32/4096 silent sinks +25.2/+19.8/+16.8/+15.0% (interpreter). A tiny consumed direct `notify` +2.5% interpreter,
+1.2% YJIT.
