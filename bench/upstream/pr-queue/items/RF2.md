---
id: RF2
repo: rails/rails
kind: perf
area: Active Support, event reporter; Action Controller structured events
reviewer: amatsuda (emitting?/consumes?, 81d95a3f74, #59056), bruno-costanzo (fragment cache gate, #59962)
branch: thomasklemm/rf2-preview
head: "3d3316326009515db2a4174f0f294523f70c263c"
base: main
built_on: "eeab6b0037"
introduced_by: 59056
depends_on: []
tracker: []
stacked_on:
alternative_of:
evidence: [bench/upstream/rf2]
impact: "Logged structured events (Action Controller request_started/request_completed at the default :info): one subscriber walk instead of two, -4.2% / -4.1% Callgrind instructions on GET /ok and /items/42 of a generated rails new --api app (Ruby 4.0.9 interpreter, A/A 0.00%), -3.8% / -3.6% under YJIT (A/A <= 0.12%, JIT-flat), one object fewer per request. Unconsumed events pay 3 objects more each: every fragment cache event at the default enable_fragment_cache_logging = false (8 -> 11 objects per read_fragment), and +6 objects per request at :warn and above (185 -> 191 at :fatal, instructions unchanged). Path runs on Rails main and Ruby master."
rank: 99
risky: false
state: held
pr:
note: "2026-12-01: paused by Thomas, too small on realistic requests (census median -0.17%); the ZJIT -3% wall is on a minimal action only. Revisit if the Event Reporter becomes the main logging path or if Active Job at :warn shows up as a real cost. Preview PR thomasklemm/rails pull 4 closed without comment, branch thomasklemm/rf2-preview kept at 3d33163260. YJIT --warmup 3000 wall rerun stopped unfinished, no claim; body draft (bench/upstream/rf2/body-draft.md) not reviewed. Earlier: 2026-12-01 (full run, bench/upstream/rf2/full, a1.xxlarge): ZJIT wall at 3d33163260, logging as generated: GET /ok -3.6% [-4.4, -2.5] (A/A -0.1%), /items/42 -2.9% [-3.8, -1.7] (A/A -0.1%), JIT-flat; at :fatal +0.4%, intervals contain 0, no cost claimed. YJIT 4.0.10 cohort -3.0%/-2.5% but not JIT-flat (one block compiled in 12-13 of 90 processes), no claim. Census (U standing in, interp 4.0.10): generated median -0.17%, 8/26 lower beyond both A/As, none higher; :fatal median 0.00%. Active Job at warn -6 to -8% Ir, 6-14 objects fewer. Waiting on Thomas. Earlier: 2026-12-01 (later): reopened for weighing at the coordinator's request; head is now the four-commit stack 3d33163260 on the fork preview (extract walk; notify_lazily/emit_event_lazily without keyword splat; Action Controller; every other non-debug handler), see bench/upstream/rf2/shapes-triage/README.md. thermos-sol approved code, messages and preview text at this head after one round of changes. Decision waits on the a1.xxlarge wall cohort and census (PM3 was closed upstream as not making a real-world difference), then Thomas. Earlier: 2026-12-01: DROP, held as a parked idea (bench/upstream/rf2/README.md). Built locally on main eeab6b0037 as 0e133c23c1 (patch in the record, never pushed, no fork branch): notify takes a block that builds the payload after its own walk found a consumer, emit_event passes it through, the three Action Controller handlers build their payloads in it instead of checking emitting? first. No per-subscriber or per-handler declaration (rafaelfranca's criterion from #58957 met). Exact for framework callers: probe 1,749 cases, 1,335 identical, 360 differ only in filter/consumes? call counts (the removed walk), 48 report a raising subscription filter with source: the event name instead of the notification name, 6 decide a subscriber added or removed while the payload is built before rather than after building it. Dropped because the one-walk form builds the payload inside notify, so unconsumed events go through emit_event's and notify's **kwargs (an empty **kwargs allocates a Hash per call on Ruby 4.0) and notify's recipients Array: +3 objects per unconsumed event against main's emitting? Hash, reversing #59056 (:warn) and #59962 (fragment cache at its default) on Rails' default fragment-cache configuration. Avoiding them needs a kwargs-free entry point (new public API, L2) or per-handler choices (#58957's rejected shape). The remaining walk cost is consumes? itself (about half of emitting?), RF7/PM3's area (#60073 open). Not run because the drop rests on object counts: 4.0.10 and master ZJIT Callgrind, a1.xxlarge wall cohort, census with CENSUS_LOGGING=generated. Overlap checked 2026-12-01: #60073 (PM3, ours, open: logger read once in consumes?/emit; independent, no shared lines), #58957 (linyiru, open, changes requested: silences notifications via emits declarations; would conflict in structured_event_subscriber.rb), #59717 (sampokuokkanen, open: needs_source_location? in notify's walk; would conflict in notify), #57134 (fxn, open: callable subscribers; docs in event_reporter.rb), #56650, #58897, #58889, #49245 (BroadcastLogger and the Started line: other files). Merged: #59056 (emitting?/consumes?), #59962 (fragment cache if: condition)."
ownership: {date: 2026-12-01, checked: ["open rails/rails PRs changing activesupport/lib/active_support/event_reporter.rb or structured_event_subscriber.rb (gh search)", "the PRs named in the brief: 60073, 58957, 56650, 58897, 58889, 49245"], hits: ["rails/rails#58957 (PR, open, linyiru): Skip structured event handlers whose event nobody consumes", "rails/rails#59717 (PR, open, sampokuokkanen): Skip capturing source_location for subscribers that don't read it", "rails/rails#57134 (PR, open, fxn): Accept callables as structured event subscribers"]}
passes:
  - {reviewer: thomas, head: "3d3316326009515db2a4174f0f294523f70c263c", date: 2026-12-01, verdict: approve, open: "go on all four commits and the trade (+2 objects per unlogged request, interpreter cost on unconsumed fragment events), via the coordinator; body not yet approved"}
  - {reviewer: thermos-sol, orb: T-01a230c7-8d7d-709a-b9f5-f88fc0850097, head: "3d3316326009515db2a4174f0f294523f70c263c", date: 2026-12-01, verdict: approve, open: "delta: lib byte-identical to its fix patch, messages and preview text approved; its two caller_depth tests withdrawn; adverse-cost numbers measured on ce073be9bc only; wall, census and Thomas not waived"}
  - {reviewer: thermos-sol, orb: T-01a230c7-8d7d-709a-b9f5-f88fc0850097, head: "ce073be9bc0b0af68059f7a305e1eeb6670e240c", date: 2026-12-01, verdict: changes, open: "caller_depth + 1 changed public caller_depth handling; seven comment lines; message and preview wording; fixes adopted verbatim in 3d33163260 except two tests (withdrawn in the delta)"}
---

# Build structured event payloads in a block passed to notify

Action Controller's request and fragment cache handlers call `emitting?` before building their payload, and `notify` then walks the same subscribers again: every filter, and `consumes?` until one consumes. With logging at `:info` that is two walks per logged event.

`notify` takes a block that builds the payload, called only after its own walk found a consumer, and `StructuredEventSubscriber#emit_event` passes it through. The handlers build their payloads in that block instead of checking `emitting?` first.

## For Thomas

Not opened. Removing the second walk saves about 4% of a minimal logged request's instructions, but every event nobody consumes then costs 3 objects more (the `**kwargs` of `emit_event` and `notify` and the recipients Array), which reverses the allocation savings of #59056 at `:warn` and of #59962 for fragment caching at its default. Record: bench/upstream/rf2/README.md.
