# RF2: one subscriber walk per logged structured event (2026-12-01)

**Reopened for weighing** (coordinator, 2026-12-01): shapes without the extra objects are in
[shapes-triage](shapes-triage/README.md); the full run (4.0.10 and ZJIT Callgrind, census with logging as generated
and at `:fatal`, ZJIT wall) measures L and H2 against main. The drop below was the first decision, on 0e133c23c1.

Lead from [the request floor](../../../docs/upstream/rails-request-floor-2026-11-30.md#candidates): on a logged
event, Action Controller's structured event handlers call `EventReporter#emitting?`, which walks the subscribers
(every filter proc, `consumes?` until one consumes), and `EventReporter#notify` then walks them again. Queue item
[RF2](../pr-queue/items/RF2.md), state `held`.

## First decision on 0e133c23c1: dropped, parked idea (superseded by the weighing above)

The one-walk change works and is exact for every caller the framework has, and it removes about 4% of the
instructions of a minimal logged request (Ruby 4.0.9: −4.2% interpreter, −3.8% YJIT, A/A ≤ 0.12%). But to walk once, the payload
has to be built inside `notify`, so events that **nobody consumes** now go through `emit_event` and `notify`
instead of stopping after `emitting?`. Each of those methods takes `**kwargs`, and on Ruby 4.0 an empty `**kwargs`
parameter still allocates a Hash on every call. With the recipients Array in `notify`, an unconsumed event costs
**3 more objects** than on main, where `emitting?` allocates only its `{ name: }` Hash. Unconsumed events are
common on paths that recently merged PRs slimmed down:

* every fragment cache event at the default `enable_fragment_cache_logging = false` (rails/rails#59962, merged
  2026-11-26): 8 → 11 objects per `read_fragment` notification, with logging at `:info`;
* both request events in apps logging at `:warn` or above (rails/rails#59056, "32 allocs → 2 allocs"): +6 objects
  per request at `:fatal` (185 → 191 for `GET /ok`), with instructions unchanged.

That trade (fewer instructions when logging, more objects when not) reverses what those two PRs bought, on Rails'
default fragment-cache configuration, so a maintainer would not take it as is. Avoiding the extra objects needs a
new entry point without `**kwargs` next to `notify` or per-handler choices about which events take the block form;
the first is new public API for a perf gain (L2 at best), the second is what rafaelfranca rejected in #58957
("isn't clear when the framework should call `emits` and when it should not"). The rest of the walk's cost is
`consumes?` itself (about half of `emitting?`), which is RF7's area and PM3's open rails/rails#60073.

Not run, because the drop follows from object counts that don't depend on the Ruby or the machine: the 4.0.10 and
master (ZJIT) Callgrind cells, the a1.xxlarge wall cohort and the census with `CENSUS_LOGGING=generated`. If the
trade is to be weighed anyway, those are the next runs (`run_triage.sh` with `--ruby 4.0.10` and
`$HOME/rubies/master-0d399335b7/bin/ruby --modes zjit`, then `--wall 30`).

## The change (local only, never pushed)

`0e133c23c1` on main `eeab6b0037` ([rf2-0e133c23c1.patch](rf2-0e133c23c1.patch)): `EventReporter#notify` takes a
block that builds the payload, called only after its walk finds a consumer; `StructuredEventSubscriber#emit_event`
passes it through; `ActionController::StructuredEventSubscriber#start_processing`, `#process_action` and
`#fragment_cache` build their payloads in that block instead of checking `emitting?` first. One test (fails on
main: the block is never called), one CHANGELOG entry. No per-subscriber or per-handler declaration.

## Triage numbers

Ruby 4.0.9 (installed on this a1-size orb; not the 4.0.10 pin, so nothing here is body evidence), Rails main
`eeab6b0037` against the change, the request-floor app ([setup](../request_floor/setup.sh), generated `rails new
--api`, production config) through `script/upstream-bench` with `rf2_floor.rb`: Callgrind instructions per request
over 200 requests after 300 warm-up, objects per request, base twice as A/A
([run_triage.sh](run_triage.sh); raw in [triage-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/triage-runs.tar.xz)). Every YJIT window was JIT-flat.

Instructions: main is the mean of its two processes, A/A their spread (the tool's `table.md`).

| Logging | Workload | Mode | main | RF2 | Δ | A/A | Objects |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| generated (`:info`) | GET /ok | interpreter | 1,177,559 | 1,127,538 | **−4.2%** | 0.00% | 258 → 257 |
| generated (`:info`) | GET /items/42 | interpreter | 1,248,485 | 1,197,875 | **−4.1%** | 0.00% | 270 → 269 |
| generated (`:info`) | GET /ok | YJIT | 685,056 | 658,812 | **−3.8%** | 0.05% | 262 → 261 |
| generated (`:info`) | GET /items/42 | YJIT | 714,229 | 688,392 | **−3.6%** | 0.12% | 274 → 273 |
| `:fatal` | GET /ok | interpreter | 887,834 | 887,522 | −0.0% | 0.03% | 185 → 191 |
| `:fatal` | GET /items/42 | interpreter | 930,961 | 930,027 | −0.1% | 0.06% | 189 → 195 |

Unconsumed fragment event ([fragment_micro.rb](fragment_micro.rb), one `read_fragment.action_controller`
notification through the floor app's subscribers at `:info`, fragment logging off as by default; the app enables
YJIT): **8 → 11 objects**. Thread CPU time per notification 4.4–5.1 µs on main and 4.9–5.2 µs with the change
(four processes each, min of 7 windows, a1-size orb: triage only, no claim; [output](checks/fragment_micro.txt)).

Per call at `:info` ([walk_split.rb](walk_split.rb), [output](checks/walk_split.txt); thread CPU, YJIT as the app enables it, a1-size orb, triage): `emitting?` 1.55–1.63 µs, of which the seven
filter procs are about 0.6 µs and `ActionController::LogSubscriber#consumes?` about 0.8 µs.

## Exactness (checked before the drop)

* **Differential probe** ([probe.rb](probe.rb), [probe_diff.rb](probe_diff.rb), [probe/diff.txt](probe/diff.txt)):
  1,749 cases through `ActiveSupport::Notifications` into the Action Controller structured event subscriber
  (start, start with nil format, completed, completed with exception, fragment), with subscribers plain, filtered
  in and out, `consumes?` true, false and raising in every order, filters raising, `emit` raising, subscribing or
  unsubscribing from inside `emit`, `ActionController::LogSubscriber` at four levels with and without a filtered
  recorder, debug mode on and off, fragment logging on and off, and a subscriber added or the logger level changed
  inside the instrumented block. 1,335 identical; 360 differ only in how often `consumes?` and filters are called
  (once instead of twice per consumed event: the walk removed). The other 54:
  * 48: a raising subscription filter is reported with `source:` the structured event name
    (`action_controller.request_completed`) instead of the notification name (`process_action.action_controller`):
    the raise now happens inside `emit_event`'s rescue, not in the handler's. On main a filter that raised only in
    `notify`'s walk was already reported that way.
  * 6: a subscriber added or removed **while the payload is built** (a `params` object whose `each_pair` subscribes
    or unsubscribes) is decided before the payload on RF2 and after it on main. No framework payload code changes
    subscriptions; a concurrent `subscribe` from another thread races on both.
  * Same events in the same order with the same payloads, tags, context, source label and frozenness to every
    subscriber in every other case, including subscribers added or the level changed inside the instrumented block.
* **Checklist:** 1 (singleton methods, prepends on subscribers): `emit` and `consumes?` overrides covered by the
  probe; 2–3 (Hash subclasses, conversions): the payload Hash is built by the handler as before and copied by
  `resolve_payload` as before; 4 (calls on user objects): filters and `consumes?` are called fewer times, nothing
  new is called; 5: results not adopted; 6 (mutation during iteration): `@subscribers.each` unchanged, the probe's
  subscribe/unsubscribe-from-`emit` cases identical; 7 (frozen): events frozen as before; 8 (load order): no new
  constants or requires. Ractor-local state: none added; `TagStack` and `context_store` are read as before, after
  the walk. Silenced events: `StructuredEventSubscriber#silenced?` unchanged, debug-only handlers probed in debug
  mode on and off.
* **Suites** (4.0.9, this orb): Action Pack 4,552 runs, 0 failures; Active Support 6,980 runs with 51 failures and 4
  errors, all in time-zone tests (`US/Eastern` is missing from the orb's tzdata), and the same totals on main.
  The new test fails on main. Receipts in [checks/](checks/).
