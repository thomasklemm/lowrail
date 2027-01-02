# Rubydex: where the work goes (2026-11-30)

Rubydex is a static Ruby index. Dead-code detection is one query on it; Ruby LSP's go-to-definition, find-references,
rename and hover are the others, and they depend on the same thing: every constant reference resolving to the
declaration CRuby would pick, quickly, and staying right when files change. Lowrail measures that on the 20 census
apps and sends upstream what is generic Ruby. Rails knowledge stays out of the core (#997, #958); the
[Rails add-on](../rubydex-rails-addon.md) stays in Lowrail as the measuring instrument that hides conventions so the
real rubydex gaps show.

## What the census shows

Raw data: [resolution-2026-11-30.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rubydex_census/resolution-2026-11-30.tar.xz)
(resolution census on main c7d71c9 and the combined build of our PRs, with each app's locked gems indexed; the add-on
run with gems; the per-candidate verdicts; the gap matrix). Scripts: [resolution.rb](../../bench/upstream/rubydex_census/resolution.rb),
[addon.rb](../../bench/upstream/rubydex_census/addon.rb), [fetch-gems.sh](../../bench/upstream/rubydex_census/fetch-gems.sh).

**Dead-code candidates** after the add-on, with gems, on the combined build: 1,725, every one classified by hand
(five reviewers, `rg` in app and gems, repros run):

| Verdict | Count | Where it belongs |
| --- | ---: | --- |
| Real dead code | 409 | the target: only these should be reported |
| Dynamic Ruby (`var::NAME`, `X.descendants`/`subclasses`, `inherited` registries, `constants` + `const_get` loops, `"Prefix::#{x}".constantize`) | 641 | generic Ruby; see "Dynamic reads" below |
| Gem or framework convention (Administrate, MiniScheduler, Pundit, AMS, Zeitwerk namespaces, engine routes) | 217 | add-on |
| Rubydex resolution bug | 91 | upstream, see the gap table |
| App registry, generated, namespace-only, external | 131 | not generic; per app |

Vendored code (236 more) is left out. 100% precision is therefore reachable only with three parts together: the
resolution bugs fixed upstream, a decision upstream on dynamic reads, and the add-on's conventions.

**Resolution** (references from app code, gems indexed, combined build): 15 apps leave 0.7–2.4% of their constant
references unresolved. campfire (9.8%), writebook (7.0%) and fizzy (6.7%) run Rails from git, which `fetch-gems.sh`
does not fetch, so those numbers are a measurement limit. Two are not yet explained: docuseal (875 of 11,031, 7.9%)
and sure (16,804 of 208,043, 8.1%), where gap 3b below is the lead. Discourse's largest unresolved names are
`<AUTO_GROUPS>`-style singleton references (#809).

**Performance**: the timings above came from a debug build and are not evidence; release-build numbers and the cause
of both outliers are in [Performance](#performance-release-build-2026-11-30) below.

## Upstream, in order

1. **RDX9, crash on re-resolve** ([#1119](https://github.com/Shopify/rubydex/pull/1119), opened ready 2026-11-30). Reopening a namespace in another document and resolving again adds
   references that share a name twice: debug builds abort, release builds list growing duplicates and stale IDs whose
   `#location` raises after a delete. Ruby LSP re-resolves on every edit. Fix is 30 lines in
   `unresolve_dependent_references`; clean against #1101, #1102 and #1091; reproduces on #1102's head.
2. **Gap matrix** (repros on CRuby 4.0.9, main and combined):

   | Gap | Census | Covered by | Plan |
   | --- | ---: | --- | --- |
   | 1 `class B < B` inside a namespace takes the inner B | 56 | #1091, #1074, issue #1073 | wait |
   | 2 two mixins found only through the superclass block each other | 19 | issue #1106, no PR | held (RDX10): needs a per-argument Name, wait for #1091 |
   | 3 class nested under its superclass in an implicit namespace | 1 | #1087, PR #1088 | wait |
   | 3b a conditional alias (`Minitest = MiniTest unless defined? Minitest`, aasm) sorted before the module turns it into an alias, so `include Minitest::Expectations` on `Object` never resolves (order dependence, see Performance) | 6 + 15,640 of sure's 16,804 unresolved | issue #811 (vinistock, correctness open); #1091 doesn't fix it | no small exact fix (RDX11 check, 2026-11-30); wait |
   | 4 compact-only namespace read from two levels deep | 1 | our issue #1117, fix held as RDX19 | wait for #1119 and the direction of #1101/#1102 |
   | 5 `include A::M` then a bare `X`: rubydex takes top-level `X` before the included module's | 1 | nothing; the fix is #1101's step 3 (quiescence pass), and #1102 adds its `final_pass` | issue, no PR ([feasibility](../../bench/upstream/rubydex_census/rdx12-feasibility/README.md)) |
   | 6 constants in mixin call arguments | 3 | our #1118 | waiting |
   | 7 `Target.prepend(self)` in a module body | 2 | nothing | issue question or add-on |
   | 8 `class Col::Create` inside `module DW` (Zeitwerk) | 21 | by design | add-on |
   | 9 `*.gemspec` not indexed | 2 | by design; #1115 for explicit paths | add-on |

3. **Dynamic reads** (641 candidates). Rubydex drops `expr::NAME` entirely when `expr` is not a constant
   (`implementation::OUTPUT_SCHEMA`, `provider_klass::CHANNEL_PARAMETERS`): find-references misses the read and the
   constant looks dead. Recording it as a reference by name only, and letting the dead-code query keep same-named
   constants, is generic Ruby and needs no configuration. Same for `X.subclasses`/`X.descendants` (core Ruby
   reflection) keeping subclasses of X. This is a design question for the maintainers, so it goes as an issue with
   census counts first, not a PR.
4. **Corpus and numbers for their harnesses.** Perf claims upstream are measured on Shopify's monolith, which outsiders
   cannot reproduce; `utils/bench` and the top-gems CI exist but no Rails apps. Offering the 20-app corpus with
   resolution and timing numbers fits #864 and #826, once release numbers exist.

Not now: incremental redesign (#960, parked by the maintainers), the DSL compiler API (#958, prototyping internally),
dead-code configuration (#1048, "a bit early"), and `self.class::X` through subclasses in the core (needs receiver
types, #809; the add-on does it, conditional on a live owner).

## Next finds: compare with CRuby (2026-12-29)

The census above looks for unresolved and unused constants, not wrongly resolved ones. The
[oracle](../../bench/upstream/rubydex_census/oracle/README.md) compares each target with CRuby's. First run: 26,962
matches, 7 wrong targets, and two unreported indexing gaps worth a small PR each, in this order:

1. RBS class aliases (`class Mutex = Thread::Mutex`): `Mutex`, `Queue`, `SizedQueue` and `ConditionVariable` are never
   declared. About 280 `.new` calls on these names in 12 of the 20 census apps (text search).
   Built as RDX14: with `YAML`, 486 places in 15 apps resolve ([evidence](../../bench/upstream/rubydex_census/rdx14/README.md)).
2. Superclass expressions (`class X < DelegateClass(Type::Value)`): constants inside get no reference. 24 in Rails. In all
   20 census apps (40,044 Ruby files, 6,477 superclass expressions) it misses one constant
   ([script](../../bench/upstream/rubydex_census/oracle/superclass-expressions.rb)). Dropped 2026-12-29: too little
   gain for another PR. A fix must also leave out blocks: visiting `Struct.new(:a) { def x; end }` would put `x` on the
   surrounding module, as main already does for `S = Struct.new(:a) { def x; end }`.

3. Doubled `DynamicConstantReference` diagnostics for call receivers and assigned values below a dynamic root: 554 in the
   20 census apps on main, 563 with RDX13 ([cases](../../bench/upstream/rubydex_census/rdx13/README.md)). Cosmetic. Built
   as RDX15.

4. Random edit sequences comparing an incremental graph with a fresh one, run 2026-12-30: RDX16 (process abort), RDX17
   (stale singleton ancestors, held), RDX18 (lost singleton classes) and an abort in another contributor's PR #1088
   ([reported there](https://github.com/Shopify/rubydex/pull/1088#issuecomment-8217911380) 2026-12-30, approved by Thomas; he sees any answer to a reply before it is posted)
   ([evidence](../../bench/upstream/rubydex_census/edits/README.md)).

5. RBS reference offsets, found by Neon and not started: in `class C < A::B[Integer]` the RBS indexer records the
   reference to `A` at the `::` and the one to `B` over the whole `A::B[Integer]`. A rename that uses these
   offsets would edit the wrong text (not run). On main, outside #1116, which covers Ruby files only
   ([probe](../../bench/upstream/rubydex_reviews/wrapup-2027-01-02/README.md)).

Then: the oracle on booted census apps.

## Order

Thomas, 2026-12-29: we can keep opening PRs and have more open at once, so there is no wait for a maintainer response
and no cap (DECISIONS). Each PR still needs an approving review, Neon's review and his OK. Eleven are open, none with a
maintainer response. Next:

1. RDX14, RBS aliases, is open as #1135 since 2026-12-30, with its precedence limits in the body
   ([cases](../../bench/upstream/rubydex_census/rdx14/README.md#what-the-slim-version-gets-wrong)).
2. RDX15, doubled diagnostics, stacked on RDX13. Open as #1137 since 2026-12-30. Cosmetic.
   Once #1134 merges, rebase it to its own commit.
3. RDX16, names counted once and released twice: aborts the process after an edit. Open as #1136 since
   2026-12-30.
4. RDX18, a class keeps its singleton when a module it extends is edited. Reviewed, held: one case in
   16 census apps.
   RDX17, singleton ancestors after reopening, is held: every version broke another edit.
   Both commits are kept in lowrail-data ([wrap-up](../../bench/upstream/rubydex_reviews/wrapup-2027-01-02/README.md)).
   RDX19, the fix for #1117, is held until #1119 has merged and the direction of #1101 and #1102 is clear. Then ask
   Thomas.
5. The included-constant issue, approved by thermos-sol and Astra. No RDX12 PR: a fix on main conflicts with
   #1101/#1102 ([feasibility](../../bench/upstream/rubydex_census/rdx12-feasibility/README.md)).

The alias-order case (RDX11) is already reported as #811, open with correctness still under consideration, and has no
small exact fix. Its filename-dependent repro goes into a PR body if there ever is one. Issue 3 (by-name `expr::NAME`)
and RDX10 stay held. Nothing comments on #1091, #1101 or #1102 without Thomas.

## Performance (release build, 2026-11-30)

Raw data: [perf-2026-11-30.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rubydex_census/perf-2026-11-30.tar.xz) (5 census runs as JSON,
sure A/B, pass traces, perf reports, debug-build runs, synthetic inputs, the dump and summary scripts). Setup: rubydex
main c7d71c9, `RELEASE=1 bundle exec rake compile` (LTO, opt-level 3; the `debug_assert` string is absent from the
`.so`), Ruby 4.0.9, [resolution.rb](../../bench/upstream/rubydex_census/resolution.rb) with each app's locked gems and
core RBS, one app per fork, runs serial. a1.large-class orb: 16 vCPUs (8 cores × 2 threads), Intel Xeon @ 2.60GHz,
31 GB. **What was measured: wall time (monotonic clock) and peak RSS (VmHWM)**, not instructions or allocations; it is a
census and triage cohort, not body evidence (that needs a1.xxlarge).

Five runs of all 20 apps; counts were identical in every run; total resolve time per run 11.5–12.2 s.

| App | Docs | Refs | Index s, median (min–max) | Resolve s | Peak RSS MB |
| --- | ---: | ---: | ---: | ---: | ---: |
| campfire | 6476 | 156836 | 0.28 (0.26–0.28) | 0.24 (0.23–0.26) | 298 (293–314) |
| casa | 11874 | 244956 | 0.37 (0.36–0.42) | 0.51 (0.44–0.52) | 427 (419–453) |
| chatwoot | 20815 | 742461 | 0.76 (0.69–0.78) | 1.14 (1.10–1.19) | 762 (753–773) |
| codetriage | 9938 | 238192 | 0.33 (0.32–0.36) | 0.39 (0.36–0.45) | 373 (371–393) |
| discourse | 26944 | 802873 | 1.09 (1.06–1.12) | 1.32 (1.30–1.38) | 987 (967–989) |
| docuseal | 10901 | 279826 | 0.36 (0.34–0.38) | 0.49 (0.40–0.50) | 422 (416–431) |
| fizzy-r82 | 9916 | 304853 | 0.35 (0.33–0.38) | 0.44 (0.36–0.45) | 398 (394–401) |
| flow | 16795 | 560078 | 0.58 (0.53–0.63) | 1.06 (0.92–1.09) | 676 (655–683) |
| hackatime | 9903 | 241678 | 0.34 (0.32–0.36) | 0.40 (0.39–0.46) | 377 (367–401) |
| lago | 22681 | 474381 | 0.65 (0.62–0.66) | 0.93 (0.86–0.96) | 686 (676–691) |
| lobsters | 8153 | 151589 | 0.28 (0.27–0.29) | 0.30 (0.23–0.32) | 313 (306–314) |
| loomio | 12368 | 325576 | 0.38 (0.37–0.40) | 0.49 (0.48–0.50) | 431 (428–441) |
| mastodon | 17704 | 366421 | 0.51 (0.51–0.54) | 0.68 (0.57–0.74) | 549 (535–554) |
| pingcrm | 6982 | 143003 | 0.25 (0.25–0.26) | 0.28 (0.24–0.30) | 272 (270–280) |
| react-starter-kit | 7034 | 147599 | 0.26 (0.24–0.29) | 0.26 (0.25–0.29) | 286 (277–295) |
| real-blog-r4 | 6749 | 141516 | 0.25 (0.24–0.28) | 0.25 (0.22–0.27) | 269 (266–296) |
| redprints-cfp | 8773 | 197582 | 0.31 (0.29–0.35) | 0.33 (0.29–0.37) | 327 (320–346) |
| sure | 18269 | 610972 | 0.63 (0.62–0.64) | 1.99 (1.77–2.09) | 741 (731–743) |
| thinkroom | 7625 | 161559 | 0.29 (0.27–0.30) | 0.27 (0.27–0.32) | 315 (313–347) |
| writebook-r82 | 5600 | 133686 | 0.24 (0.23–0.28) | 0.19 (0.18–0.22) | 233 (216–248) |

Resolve takes about 1–1.5× indexing everywhere except sure (3.2×). Peak RSS grows with documents, about 37 KB each.

**Chatwoot's debug outlier is a debug assertion, not resolution.** `Declaration::add_reference` runs
`debug_assert!(!references.contains(..))`, a linear scan per added reference, so a declaration with n references costs
n²/2 comparisons in debug builds only. Chatwoot (Sorbet runtime) has 81,872 references to `T` and 67,296 to `T`'s
singleton; the sum of squared per-declaration reference counts is 12.5 × 10⁹ against discourse's 1.9 × 10⁹. Debug CLI,
same paths: chatwoot resolve 36.1 s with the assertion, 4.9 s without; discourse 11.1 s and 6.4 s. Release builds
don't contain it. A `debug_assert` costing 30 s on a Sorbet app slows rubydex's own debug tests and CI at most; no
upstream change proposed.

**Sure's release outlier is gap 3b, and 3b is an order dependence.** aasm 5.5.1's `lib/aasm/minitest.rb` starts with
`Minitest = MiniTest unless defined? Minitest`. Rubydex sorts definitions by URI, `aasm-5.5.1` before
`minitest-5.27.0`, so the alias definition creates `Minitest` as a `ConstantAlias` (to the unresolvable `MiniTest`), and
minitest's 17 `module Minitest` definitions attach to it. `Minitest::Expectations` is then never declared, minitest's
`class Object; include Minitest::Expectations; end` stays unresolved, and `Object`'s ancestors stay `Partial`. Every
class's chain then stays partial, so about 45,600 `Unit::Ancestors` are re-linearized on each further pass of the
convergence loop (pass trace: 1.07 M, 2.15 M, 3.21 M cumulative `linearize_ancestors` calls, against 1.12 M total with
the aasm line removed), and the loop only stops once a pass makes no progress. Same paths with only that aasm line
removed, 5 alternating runs each: resolve 1.14 s median (1.09–1.20) against 1.93 s (1.81–2.07), and sure's unresolved
app references fall from 16,804 to 1,164. Minimal repro (`synthetic/uri-order.txt`): `Foo = MissingFoo unless
defined?(Foo)` in `a/alias.rb` and `module Foo; module Bar; end; end` in `a/foo.rb` make `Foo` an alias and drop
`Foo::Bar` from `Object`'s ancestors; renaming the alias file `a/z_alias.rb` makes `Foo` a module. Present on #1102's
and #1091's heads (sure resolve 1.89 s and 2.01 s). A synthetic input with N classes under a poisoned `Object` costs
about 1.5–1.9× the clean resolve at N = 4,000 and 16,000 (one extra pass, linear in N), so the slowdown is a constant
number of extra full passes, not a super-linear term.

No small exact fix: which kind wins when an alias and module definitions share a name is a design question (CRuby
skips the conditional alias when the module loaded first; rubydex does not model `defined?`), and it touches the code
#1101 and #1102 rework. Plan: replace gap 3b's "issue" with this two-file repro, framed as order dependence (#1101's
concern), once the earlier items have gone out. Retrying partial ancestors only when something they depend on changed
would bound the cost generally, but that is the convergence redesign #1102 is doing. No queue item.

**RDX11 feasibility check (2026-11-30): still no small exact fix**, so no branch, no queue item and nothing posted
([raw data](../../bench/upstream/rubydex_census/alias-order/README.md)). The case is already reported as #811, assigned
to vinistock, who wrote that correctness is still open ("how to ensure a more accurate approximation"). On main 0e26767
and on #1091's head, all four guarded forms (`unless defined?` modifier and block, `if !defined?`, `||=`) and the
unconditional alias flip between alias and module with the filename, so the dependence is in how alias and namespace
definitions merge, not in the guard; #1091's CONDITIONAL rule skips same-owner writes. A guard rule would need a new
`defined?` flag in both indexer backends (conflicting with #1091's flag bit and alias-definition lines) and still
picks a load order. After deleting the module's file, an incremental resolve leaves a Module that a fresh resolve
makes an alias. Fixing that is the invalidation work #1102 redesigns. Options: wait for #1091 and #1102, then propose
extending #1091's conditional rule to same-owner namespace definitions; or, for the census only, leave aasm's
`lib/aasm/minitest.rb` out of indexing. Commenting on #811 needs Thomas.
