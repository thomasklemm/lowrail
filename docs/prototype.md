# Lowering prototype (archived)

Lowrail began as an engine that booted a Rails app, learned what is fixed after boot (schema, routes, config, templates) and
replaced parts of it with specialized Ruby that it could prove equivalent. Everything else kept running unchanged.

**It was stopped because it did not get faster where it counts.** On 2026-10-21 and 22, single pages in the interpreter
ranged from 15% fewer instructions to 0.4% more. Under YJIT, which production uses, an exploratory run of the blog page
took 10.7% longer per request. The same measurements found avoidable work in Rails itself, and maintainers merged the fixes.
Lowrail turned to upstream work on 2026-11-02 and paused the engine on 2026-11-27. Thomas archived it on 2026-12-21
([decision](DECISIONS.md#lowrail-reoriented-toward-upstream-fixes-and-advisory-types-2026-11-02)).

## Restoring the engine

* **Run it or reproduce older evidence:** `git worktree add ../lowrail-engine engine-archive-2026-12-21`. The
  [tag](https://github.com/thomasklemm/lowrail/tree/engine-archive-2026-12-21) has the Rust core, the runtime and its
  passes, their tests and gates, `bench/request_pairs.rb` and `lowrail bench`. Its README and
  `docs/development/testing.md` describe the gates (`script/gate`).
* **Bring it back to main:** revert the commit "Remove the archived lowering engine" (`git log --grep`). That reverses
  Thomas's decision, so ask him first.

## Its documents

They left main on 2027-01-01. Read them at the last commit that had them, with later corrections the tag lacks:

| Looking for | Go to |
| --- | --- |
| Results, design, invariants and how to use it | [prototype.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/prototype.md) |
| Decisions | [decisions-prototype.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/decisions-prototype.md) |
| Passes and their measurements | [docs/passes](https://github.com/thomasklemm/lowrail/tree/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/passes) |
| Benchmark protocol and results | [bench.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/bench.md) |
| Sealed tier | [sealed.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/sealed.md) |
| Advisory types | [types.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/types.md), [types-usefulness.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/types-usefulness.md) |
| App compatibility | [compat.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/compat.md) |
| First upstream findings, October 2026 | [upstream.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/upstream.md) |
