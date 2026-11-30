# Rubydex: where the work goes (2026-11-30)

Rubydex is a static Ruby index. Dead-code detection is one query on it; Ruby LSP's go-to-definition, find-references,
rename and hover are the others, and they depend on the same thing: every constant reference resolving to the
declaration CRuby would pick, quickly, and staying right when files change. Lowrail measures that on the 20 census
apps and sends upstream what is generic Ruby. Rails knowledge stays out of the core (#997, #958); the
[Rails add-on](../rubydex-rails-addon.md) stays in Lowrail as the measuring instrument that hides conventions so the
real rubydex gaps show.

## What the census shows

Raw data: [resolution-2026-11-30.tar.xz](../../bench/upstream/rubydex_census/resolution-2026-11-30.tar.xz)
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

**Performance**: the extension built here is a debug build, so its timings are not evidence. One outlier stands out
anyway: chatwoot resolves in 56 s against 24 s of indexing, while discourse, with 7x the references, resolves in 19 s.
Release-build measurement and profiling run in a separate orb.

## Upstream, in order

1. **RDX9, crash on re-resolve** ([#1119](https://github.com/Shopify/rubydex/pull/1119), opened ready 2026-11-30). Reopening a namespace in another document and resolving again adds
   references that share a name twice: debug builds abort, release builds list growing duplicates and stale IDs whose
   `#location` raises after a delete. Ruby LSP re-resolves on every edit. Fix is 30 lines in
   `unresolve_dependent_references`; clean against #1101, #1102 and #1091; reproduces on #1102's head.
2. **Gap matrix** (repros on CRuby 4.0.9, main and combined):

   | Gap | Census | Covered by | Plan |
   | --- | ---: | --- | --- |
   | 1 `class B < B` inside a namespace takes the inner B | 56 | #1091, #1074, issue #1073 | wait |
   | 2 two mixins found only through the superclass block each other | 19 | issue #1106, no PR | PR (queue) |
   | 3 class nested under its superclass in an implicit namespace | 1 | #1087, PR #1088 | wait |
   | 3b an unresolvable `include` on `Object` (minitest 5 + aasm) stops placeholder namespaces, so `class A::B` is never declared | 6 + most of sure's 16,804 unresolved | nothing | issue |
   | 4 compact-only namespace read from two levels deep | 1 | our #1117 | wait for #1102 |
   | 5 `include A::M` then a bare `X`: rubydex takes top-level `X` before the included module's | 1 | nothing (the #1101 design doc names the mechanism) | issue |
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

## Pacing

No external PR opened since early October has a review, including ours. Each new PR spends goodwill, so the order is:
one crash fix with a two-line repro (RDX9), then the #1106 fix, then issues with minimal repros (3b, 5, dynamic
reads). Nothing comments on #1091, #1101 or #1102 without Thomas.
