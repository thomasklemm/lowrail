# Lowrail — plan for the first iteration

> **Paused (2026-11-27, Thomas).** This plan is not being pursued. The runtime lowering failed the YJIT gate and
> the default build lowers nothing, while Lowrail's measurements of real apps found small fixes that maintainers
> merged, so Lowrail reoriented toward upstream fixes on 2026-11-02
> ([DECISIONS](DECISIONS.md#lowrail-reoriented-toward-upstream-fixes-and-advisory-types-2026-11-02)). On 2026-12-21
> the engine (`src/` and the lowering runtime in `gem/`) and `bench/request_pairs.rb` left main; it is at the tag `engine-archive-2026-12-21`
> ([restoring the engine](prototype.md#restoring-the-engine)). The plan below is kept as it stood; the engine's
> results and reference are in [prototype.md](prototype.md).

Lowrail lowers what it can of a Rails application into specialized Ruby and
leaves everything else alone. It is deeply inspired by
[Roundhouse](https://github.com/rubys/roundhouse), but makes a different bet:

| | Roundhouse | Lowrail |
|---|---|---|
| Rails at runtime | replaced by a small Ruby runtime | the real Rails, every gem, unchanged |
| Supported subset | apps with zero error diagnostics | **every** Rails app; unsupported code just isn't lowered |
| Targets | ~12 languages | lowered Ruby (MRI ISeqs); Spinel maybe later |
| Knowledge of the app | static analysis of source | static analysis **plus a real boot** plus observed types |
| Implementation | Rust | Rust (Prism and Rubydex as native crates) |
| Correctness bar | emitted app passes its tests | the app's own test suite gives *identical per-test results* with Lowrail on and off |

## 0. What changed since this plan (2026-10-20)

The sections below are the original first-iteration plan, kept for context.
Where they disagree with this section, this section wins.

1. **Exactness covers mid-request mutation.** Entry-time guards plus
   `method_added`-style hooks are not enough. A warmed process can suppress
   hooks, and a lowered region can evaluate app code (`to_param`, helper
   arguments) that changes the very methods it inlined. Both former default
   passes were quarantined for this
   ([endpoint.md](passes/endpoint.md#source-arm-quarantine)). §3.3's
   "known holes" are therefore refusals, not documentation items.
2. **Speed claims (contract 4).** The primary gate is interpreter instruction
   counts under the fixed-heap/A/A protocol in [bench.md](bench.md). YJIT
   counts only when every window passes the JIT-flat gate. So far no
   whole-request YJIT cohort has passed, and ZJIT is diagnostic only.
3. **Where the speed is (answers §2 and M0).** Single-site specializations,
   guard elision, callbacks, template lookup, ERB literals and small
   component replacements mostly measure or estimate below 1 % of real
   requests. The exceptions are app-specific: `inertia/config_bind` is
   estimated at 0.5–2.8 % on JSON routes, and digest memo helped one private
   page ([decisions-prototype](decisions-prototype.md)). Whole-endpoint lowering of the render path is
   the only measured large lever (−26 %/−37 % handwritten, events kept, upper
   bounds). Certifying it from the call site costs more than it saves.
4. **Two tiers.** *Guarded* (default, any app, unchanged contract) and
   *sealed* (opt-in). In the sealed tier the app accepts a no-mutation-after-boot
   contract, checked by its own test suite through `lowrail seal-check`, so
   endpoints can be compiled ahead of time without per-call checks. Apps
   outside the contract keep running guarded, with a ledger of what to change.
5. **Targets.** Rails 8.1.4 and Ruby 4.0.7 are primary. Ruby 4.1 is being added as a
   second matrix column, with ZJIT as a diagnostic execution mode. Spinel
   remains out of scope.
6. **Delivery no longer overrides `load_iseq`.** Native translation, cache
   output and explicit eval preserve existing load hooks and adapter selection.
   Bundlebun's order-sensitive integration loading requires a targeted no-op;
   Redprints loses its fast-path hits ([loaders.md](https://github.com/thomasklemm/lowrail/blob/engine-archive-2026-12-21/docs/loaders.md)).
7. **Discovery first, lowering parked (2026-11-02).** Runtime lowering failed
   the YJIT gate and stays parked. Lowrail's measurements are now used to fix
   avoidable work upstream (Rails, gems, YJIT/ZJIT, apps), where maintainers
   have merged a series of such changes, and to power advisory types/MCP that
   need no lowering. Contract §1 still binds the runtime gem; it just gains no
   new passes for now. [Decision and stop list](DECISIONS.md#lowrail-reoriented-toward-upstream-fixes-and-advisory-types-2026-11-02).

## 1. Contract

1. **Boots everything.** Any Rails app with any gems boots and runs with
   Lowrail installed. A missing, stale, or incompatible build is a no-op, never
   an error.
2. **Identical test outcomes.** For every test, outcome with `LOWRAIL=1` equals
   outcome with `LOWRAIL=0`. This is checked by `lowrail verify`, not assumed.
3. **Every specialization is guarded.** Lowered code runs only while the boot
   facts it assumed still hold; otherwise the original body runs. Fallback is
   always the user's own code.
4. **No speed claim without a benchmark.** Performance claims cite a
   reproducible measurement against the same app without Lowrail, YJIT on.
5. **Diagnostics are a ledger.** "Not lowered, because …" is recorded per
   method; it is the equivalent of Roundhouse's warning ledger. There are no
   blocking errors: an app we cannot lower at all still runs.

## 2. Where the speed has to come from (open question #1)

Roundsnap (roundhouse#591) measured **no** throughput gain from ISeq delivery
alone, and Bootsnap already caches ISeqs. Roundhouse is fast because it
replaces Rails. Lowrail keeps Rails, so speed can only come from
**specializing code under facts that are fixed after boot** and that YJIT
cannot see or cannot assume:

- method resolution after boot (devirtualize `send`/`public_send`/`try`,
  `respond_to?` branches, delegation and `method_missing` chains);
- configuration read on hot paths (`config.x` branches, instrumentation with
  no subscribers, feature flags) — folded under a guard;
- schema and reflections (attribute access, type casting, association readers);
- callback chains and filter chains flattened per class;
- view rendering: template/partial resolution resolved at build time, locals
  known, helpers specialized;
- route generation (`*_path` helpers) specialized per route.

**Milestone M0 measures this before we invest further** (see §8). If the
specializable share of hot frames in real apps is small, the performance half
of Lowrail is a no-go and the type/MCP half stands alone.

## 3. Architecture

```
            build time (CI / deploy, like assets:precompile)
┌──────────────────────────────────────────────────────────────────┐
│  lowrail facts   boot app (RAILS_ENV=test, eager_load!) in Ruby,  │
│                  dump boot facts: modules, ancestors, method       │
│                  owners/source locations/visibility, schema,       │
│                  reflections, callback chains, routes, config      │
│  lowrail profile (optional) run test suite with type/hotness       │
│                  sampling → observed arg/return classes           │
│                         │                                          │
│                         ▼                                          │
│  Rust core: Prism parse ─► program model ◄─ Rubydex index          │
│           types = static ⊔ boot facts ⊔ observed                   │
│           lowering passes ─► guarded, line-preserving splices      │
│                         │                                          │
│  lowrail build   ruby helper compiles lowered files to ISeq        │
│                  binaries + manifest (facts per unit)              │
└──────────────────────────┬───────────────────────────────────────┘
                           │ .lowrail/manifest.json + iseq/*.bin
┌──────────────────────────▼───────────────────────────────────────┐
│ runtime gem  load_iseq hook (after Bootsnap): serve lowered ISeq   │
│              if source digest matches, else fall through           │
│              guards: per-unit state, reset by method_added/        │
│              include/prepend/extend hooks, lazily revalidated      │
└──────────────────────────────────────────────────────────────────┘
  lowrail verify  test suite LOWRAIL=0 vs 1, per-test identity,
                  fast-path hit counts, bisection → denylist
  lowrail mcp     types, method facts, "why not lowered", RBS/RBI
```

### 3.1 Boot facts

A Ruby helper boots the app exactly as its tests do and records what static
analysis of Ruby cannot know: every module and its ancestors, every method's
owner, `source_location`, visibility and parameters (including methods made by
`define_method`, `class_eval` strings, `delegate`, `attribute`, associations),
AR columns and reflections, callback chains, routes, and relevant config.
roundhouse#788 showed generated methods can be traced back to source spans;
Lowrail reuses that idea but keeps the real methods running instead of
materializing a replacement app.

### 3.2 Program model and types

Learned from Roundhouse: whole-program merging gives very precise types at
the bottom layer (schema → attribute types, associations → `Relation[T]`,
controller ivars → view locals), with a bounded fixpoint over return and
parameter types. Lowrail adds two sources Roundhouse does not have: boot facts
(ground truth for method resolution) and observed types from a test run.
Types are a hint for lowering only when backed by a guard; otherwise they feed
the MCP server and RBS/RBI generation.

### 3.3 Lowering = guarded, source-preserving specialization

A lowered method keeps its name, parameters, and original body; the
specialized body is added in front of it on the `def` line, so line numbers,
backtraces of the fallback, `instance_methods`, and `ancestors` stay exactly
as before:

```ruby
def title_for(record) if ::Lowrail::G[17] || ::Lowrail.check(17) then <specialized>; else
  original body unchanged
end; end
```

Each unit (here 17) lists its facts, e.g. "`Article#title` is owned by
`Article`, defined at article.rb:12, public". `G[17]` is `nil` (unchecked),
`true`, or `false`. Hooks on `method_added`, `singleton_method_added`,
`method_removed`/`undefined`, `append_features`, `prepend_features`, and
`extend_object` reset to `nil` every unit whose facts mention the affected
method name; the next call revalidates. Test doubles (`Minitest::Mock#stub`,
RSpec `allow(...).to receive`) therefore switch the method back to its
original body while stubbed, and back to the fast path afterwards.

Known holes, to be covered by `verify` and documented: a class that overrides
`method_added` without calling `super`, methods defined in C after boot, and
code that inspects ISeqs or `RubyVM::AbstractSyntaxTree.of`.

Passes are small and explicitly ordered, and each one records what it could
not lower and why (Roundhouse's ledger pattern).

### 3.4 Delivery

`RubyVM::InstructionSequence.load_iseq`, the seam Bootsnap uses, prepended
after Bootsnap. It covers app files **and** gem files, so Rails itself can be
specialized. The manifest is keyed by absolute path plus SHA-256 of the
source; Ruby description and compile options must match the build, else
Lowrail is a no-op. Off in development by default.

### 3.5 Verification

`lowrail verify` runs the app's suite twice (Minitest and RSpec reporters
ship with the gem), compares per-test outcome identities, and reports how
often each unit's fast path ran, so that "green" is not vacuous. A divergence
is bisected to the responsible unit, which goes on a per-app denylist with
the failing test as evidence.

### 3.6 Types, MCP and editor

Roundhouse's MCP tools (`type_at`, `can_be_nil`, `references`, `traceroute`,
`diagnostics`, `wont_lower`) carry over, backed by the richer model, plus:
`method_facts` (owner, source, generator of a generated method), `why_not_lowered`,
and RBS/RBI generation for app code. LSP comes after MCP.

## 4. Why Rust

We considered Go: a garbage collector makes the cyclic program model
(classes ↔ methods ↔ call sites ↔ types) simpler, which is why TypeScript's
compiler moved to Go. That move was a near line-by-line port of an existing
GC-based codebase. Our existing codebase is Roundhouse, in Rust, and both
libraries we depend on most are first-class there: Prism has official Rust
bindings (`ruby-prism`), and Rubydex *is* a Rust crate, which Go could only
reach through cgo plus a Rust toolchain. Rust also lets us reuse Roundhouse
pieces (ERB compiler, method catalog, parts of the analyzer).

Cycles are handled the way Rubydex does it: arenas and typed IDs instead of
owning pointers. If that turns out to dominate the effort, we revisit; the
CLI, gem, manifest and fact formats do not depend on the language.

The binary ships in platform-specific gems, like `tailwindcss-rails`.

## 5. Repository layout

```
src/main.rs         CLI: facts, profile, build, verify, mcp, bench
src/facts/          boot fact schema and loader
src/model/          program model (arenas + IDs), type inference
src/lower/          passes, splice planner, ledger
src/build/          ISeq compilation driver, manifest
src/verify/         differential test runner, bisection
src/mcp/            MCP server
gem/                runtime gem: loader, guards, fact dumper, reporters
testdata/apps/      corpus pins (real-blog, Campfire, Writebook, Mastodon, Lobsters)
```

## 6. Corpus and gates

Start with Roundhouse's corpus: real-blog (Rails 8.1.4, 21 tests, green
under real Rails), Campfire, Writebook, Lobsters, Mastodon. Each app is a
gate: `verify` must report identical outcomes, and the fast-path hit counts
are tracked over time.

## 7. Decisions still open

1. **Granularity:** whole-file ISeq with in-method splices (current design)
   vs. replacing methods after boot. The former keeps reflection unchanged;
   the latter avoids touching files.
2. **Scope:** app code only, or Rails and gems too. M0 data decides; the hook
   supports both.
3. **When to build:** deploy step only, or also a cached build for test runs
   in CI (needed for `verify`).
4. **Guard granularity:** per method name (now) vs. per (class, method).

## 8. Milestones

- **M0 — Measure.** Profile corpus apps under YJIT (request benchmarks and
  test suites), classify hot frames as specializable-under-boot-facts or not.
  Go/no-go for the performance half.
- **M1 — Vertical slice.** facts → Prism → one simple pass → ISeq →
  injection → real-blog identical under `verify`. Proves the pipeline and the
  guard model, not speed.
- **M2 — Verifier.** Minitest/RSpec reporters, per-test identity, fast-path
  counters, bisection, denylist; three corpus apps identical.
- **M3 — Types and MCP.** Program model with three type sources, MCP server,
  RBS/RBI generation.
- **M4 — Performance passes** in the order M0's data suggests, each with a
  benchmark.
- Later: LSP, Spinel.

## 9. Strategy after M0 (2026-10-20)

Inputs: M0 on real-blog, Campfire and
[Private Rails app with Inertia Rails](m0/private-inertia-app.md), and Roundhouse's
`futamura` and `fractal` targets, which specialize Rails *inside* Rails:

- In-Rails specialization has a ceiling. Futamura's query-chain
  specialization was a null result (Campfire 4.83 → 4.61 ms); planning
  preload work once was a real one (room chain 4.78 → 3.82 ms, `Account.first`
  167 → 98 µs); on Lobsters both together gave 1.02× per pass. Keeping real
  Active Record objects caps gains at roughly 2×.
- Whole-route replacement (serving an eligible GET route from fully lowered
  Ruby inside a `Ruby::Box`) gave 2.3–4.7× per route, but enabling
  `RUBY_BOX=1` slowed every Rails route by ~19 %, so the app gained 1.17×.

Decisions:

1. **Lowrail stays "all apps, all gems, Ruby 3.4+".** Box-based route
   replacement is an optional later mode for Ruby 4.1+, not the base design.
2. **Passes are chosen by measured cost**, in this order:
   a. per-request work on boot-fixed inputs, memoized under a guard on its
      inputs (Private Rails app with Inertia Rails: asset-version digest
      12.8% self; Campfire importmap/CSP
      URL work 34.8 % inclusive on cached pages);
   b. Active Record plans computed once (preload trees, association scopes,
      attribute/type dispatch), following futamura's measured preload win;
   c. view and route helpers (small per call, many calls).
3. **Two guard styles, picked per pass.** Per-call-site guards
   (`(guard) ? fast : original`, ~2.3 ns under YJIT) for expression-level
   rewrites; whole-method variants selected at load time (fractal's model:
   a normal `def` per variant, own ISeq and JIT profile, reinstalled when a
   guard fails) for method-level rewrites.
4. **See everything that gets built.** Beyond `eager_load!`: force lazy
   generation (schema, attribute methods, templates, routes, I18n), capture
   generated code with `TracePoint(:script_compiled)`, and record a test run
   (definitions after boot, observed types) as a third fact source.
5. **Frozen string literals stay the app's decision.** Lowrail does not turn
   on Freezolite or `frozen_string_literal` by default: freezing a literal
   changes observable behavior (`FrozenError`, `frozen?`, identity) and
   cannot be proven safe in general. Lowrail must deliver correctly next to
   it. A later, optional `lowrail observe --frozen-literals` could run the
   suite with `-W:deprecated` (chilled-string mutation warnings) and list
   files without observed mutations as a recommendation, not a proof.
