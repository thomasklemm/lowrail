# Lead: `respond_to?` then `extend` under ZJIT (2026-11-29)

sferik opened hashie issue 665 on 2026-11-29 12:24 UTC: under YJIT, `Hashie::Extensions::SymbolizeKeys.symbolize_keys`
and `StringifyKeys.stringify_keys` throw away compiled code on every call, because `hash.respond_to?(:symbolize_keys!)`
is followed by an `extend` that defines that method on a new singleton class. The issue has a minimal repro (a false
`respond_to?(:foo)`, then `extend` with a module that defines `foo`).

**Nothing goes upstream from here** (Thomas, 2026-11-29): no comment on the issue and nothing built for it. This note
only answers one question for us: does the same repro invalidate or side-exit under ZJIT?

## Answer

| Ruby | YJIT | ZJIT |
| --- | --- | --- |
| 4.0.10 `a704b7cd95` | one invalidation per call, as reported | **one side exit per call** (`patchpoint_no_singleton_class`), no recompilation after the first 15,000 calls |
| master `0d399335b7` (2026-11-27) | one invalidation per call | **neither**: 1 side exit in 30,000 calls, no counter moves after the first 15,000 |

* **YJIT, both Rubies:** `invalidation_count` rises by 5,000 per 5,000 calls and the code region by about 2.4 MB per
  batch, in the minimal repro and in `symbolize_keys` itself. sferik's report reproduces here.
* **ZJIT 4.0.10:** no invalidation loop, but every call leaves compiled code through the singleton-class patch
  point: 30,245 side exits in 30,000 calls, in both scripts. It compiles 7 methods in the first three batches and
  then stops; the code region stays at 12 KB.
* **ZJIT on master:** after one `guard_type_failure` exit and one recompile it stops assuming anything about
  singleton classes: the sends fall back with reason `singleton_class_seen` (90,359 dynamic sends in the minimal
  repro) and no exit or compile counter moves in batches 4 to 6. In `symbolize_keys` there are 14 exits during the
  first 10,000 calls (unprofiled sends and stubs) and none after.

So master's ZJIT already handles this pattern by giving up the assumption, which is what the issue's last paragraph
wishes YJIT did. The lead for us is the 4.0 behavior: ZJIT 4.0.10 side-exits on every call of any method that
extends a fresh object, and whether a 4.0 backport of master's `singleton_class_seen` fallback exists or is planned
was **not checked**.

## Runs

[repro.rb](repro.rb) is the issue's minimal repro and [hashie_keys.rb](hashie_keys.rb) calls
`Hashie::Extensions::SymbolizeKeys.symbolize_keys` on a small nested Hash (hashie master `18fe785`, `lib` unchanged
by our open work). Both run 6 batches of 5,000 calls and print, per batch, the counters that moved
([repro_counters.rb](repro_counters.rb): YJIT's `invalidation_count`, `code_region_size` and `compiled_iseq_count`;
every ZJIT counter that names an invalidation, exit, compilation or patch point). Output per Ruby and mode is in
`out/`; the `.stderr` files are `--zjit-stats` dumps.

```
ruby [--yjit | --zjit --zjit-stats] repro.rb
ruby -I HASHIE/lib [--yjit | --zjit --zjit-stats] hashie_keys.rb
```

The files also print microseconds per call. Those are single runs on a shared 8-CPU orb with no A/A control, so
they are **not** a timing result; the counters are the finding. For orientation only: the minimal repro takes about
1 to 3 µs per call interpreted and under ZJIT on both Rubies, and 60 to 110 µs under YJIT.

Not run: sferik's benchmark fixture, `stringify_keys`, the proposed `is_a?`/`method_defined?` check, other ZJIT
revisions.
