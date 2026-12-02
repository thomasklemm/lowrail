---
id: RF1
repo: rails/rails
kind: perf
area: Action View, LookupContext
reviewer: jhawthorn
branch: thomasklemm/lookup-context-star-formats
head: "6f19837d40b94bcd50b1f6d306bc6910982cb768"
base: main
built_on: "8b77cc819b"
introduced_by: 35661
depends_on: []
tracker: []
stacked_on:
alternative_of:
evidence: [bench/upstream/rf1]
impact: "Requests whose negotiated formats include */* to a controller with rendering support: curl, k6, wrk, health checks, HTTP clients sending the wildcard, and browser requests under load_defaults 8.2 (strict_accept_header), unless a format parameter or other negotiation override takes precedence. LookupContext#formats= expanded */* to all 36 registered MIME symbols and validated each, 3.5% of a minimal JSON request interpreted and 4.5% under YJIT and ZJIT (docs/upstream/rails-request-floor-2026-11-30.md). Census workloads send text/html, so census reach is about 0. Path runs on Rails main and Ruby master."
rank: 3
risky: false
state: merged
pr: 60072
note: "Body micro from body/RF1-ips-gated: upstream-bench --ips 5 YJIT core 2, +56.8% with A/A 0.30% (195.4k / 194.8k → 305.9k), JIT-flat in 15 windows. Timing (a1-size orb, 16 vCPU Intel Xeon @ 2.60GHz, core 2, nothing else running): body script rf1_ips.rb best of 5, main 242.9k / 250.3k (A/A 3%), branch 453.3k i/s (body/RF1-ips-body); ZJIT --wall 30 rounds GET */* −1.9% [−2.8, −1.2], A/A −0.5% [−1.4, +0.4], JIT-flat (body/RF1-wall-zjit); upstream-bench YJIT benchmark-ips on the whole request read −1.5% i/s with A/A 0.74% and the unchanged JSON control −0.9%: This five-round ips result does not establish a wall-time loss under the ≥30-round cohort gate; no YJIT whole-request timing conclusion is drawn (body/RF1-ips). The ungated native body micro (body/RF1-ips-body) is replaced by a gated rerun (body/RF1-ips-gated). 2026-11-30: built on main 8b77cc819b. Accepted boundary: when an app's custom default_formats contains a value absent from the current MIME registry, wildcard expansion uses it without validation, as nil and [] already do. This includes a valid custom subset made stale by later unregistration. Action Dispatch refreshes its registry-backed defaults only while default_formats still points to its tracked Array; it deliberately preserves custom lists. Array subclasses may observe an additional uniq! on the internal dup when */* is present; the caller's Array remains untouched. Head history: 50b186a64f (first build), f8620b2eaf (opus message), af2ad81e4c (validate_formats lists each invalid value once, since validation now runs before uniq!), bb3ef0c04e (thermos-sol: defaults read before validating, so lazy loading installs the MIME validator; isolated-process test), b7c28a0972 (thermos-sol's duplicate control measured bb3ef0c04e at +40.5% instructions for formats = [:html, :json] * 4, interpreter: requested formats are de-duplicated before validating again, as on main, and again after appending defaults; template.rb back to main); 6f19837d40 (2026-12-01, after skipkayhil asked why either test change was included: subprocess test for */* before ActionView::Base loads removed, since it only guards reading the defaults before validating in a state that is hard to reach and costs a subprocess; extra assertion kept, slimmed to [:invalid, \"*/*\", :invalid], as the only Action View test that fails if */* skips validating the explicit formats or if validation moves before uniq!; lib code and commit message unchanged; mutant receipts in bench/upstream/rf1/tests-trim; reply https://github.com/rails/rails/pull/60072#issuecomment-7302977013)."
ownership: {date: 2026-11-30, checked: ["open PRs cross-referencing #35661","open PRs naming formats= that change actionview/lib/action_view/lookup_context.rb"], hits: ["names formats=, changes its file (22 open PRs name it): rails/rails#39476 (PR, open, tenderlove): Remove HTML fallback for JS requests"]}
passes:
  - {reviewer: opus, orb: T-01a22e31-63e3-770e-a77e-5225b77ec4fe, head: "50b186a64fe3c7696ace01295a88708da1b9635b", date: 2026-11-30, verdict: changes, open: "code approved; commit message, body paragraphs 1-2 and impact replaced with its text verbatim (browsers pay it under strict_accept_header); amended to f8620b2eaf, same tree"}
  - {reviewer: thermos-sol, orb: T-01a22e31-5b50-779f-bf45-498a5838d1b5, head: "f8620b2eaf487dfcb7c7fb236779f1676bc4709b", date: 2026-11-30, verdict: changes, open: "P2: validating before reading default_formats rejected 30 registered symbols when ActionView::Base was not yet loaded; its correction (read defaults first) adopted in bb3ef0c04e with an isolated-process test; body, commit message, impact and note replaced with its text"}
  - {reviewer: thermos-sol, orb: T-01a22e31-5b50-779f-bf45-498a5838d1b5, head: "bb3ef0c04ece9a0db60c3069c3a9e7ca0782f952", date: 2026-11-30, verdict: approve, open: "code, body and commit text approved; own 144-case differential main vs head, zero differences; wording fixes applied (subclass caveat removed, After rewritten); asks for a duplicate-heavy valid-format control in the bench ([:html, :json] * 4); does not sign off the perf gate"}
  - {reviewer: opus, orb: T-01a22e31-63e3-770e-a77e-5225b77ec4fe, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-11-30, verdict: approve, open: "delta since 50b186a64f: uniq(uniq(a) + d) == uniq(a + d), error message as main, side-effect order of main restored; own edge differential identical to the approved 50b186a output; nit not applied (new test could drop locale:, variants:, handlers:)"}
  - {reviewer: thermos-sol, orb: T-01a22e31-5b50-779f-bf45-498a5838d1b5, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-11-30, verdict: approve, open: "code and unchanged body/commit text approved; template.rb equals main and tests equal bb3ef0c byte for byte; receipts checked (lazy 36/36, focused as bb3ef0c, probe 45 + 4 tracing, mutants, suites); performance gate and BENCH_TABLE pending the new-head runs"}
  - {reviewer: opus, orb: T-01a22e31-63e3-770e-a77e-5225b77ec4fe, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-11-30, verdict: changes, open: "BENCH_TABLE numbers confirmed; must-fix adopted verbatim: 'objects unchanged' cut (browser Accept +1 object from the pre-validation uniq!); record fixes: floor range −2.4% to −3.3%, A/A bound only for request rows, +1 object in note, provenance lines name the Rails trees"}
  - {reviewer: astra, orb: T-01a22ea3-468f-7525-8c2b-e94e6a0cd208, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-11-30, verdict: approve, open: "3,702 result groups matched incl. lazy-load readers and 20 reloads; nonblocking boundaries: unsynchronized MIME registry mutation during assignment, Array subclasses redefining concat/all?; no universal subclass/concurrency equivalence claim; benchmark section with thermos-sol; receipts bench/upstream/rf1/astra"}
  - {reviewer: thermos-sol, orb: T-01a22e31-5b50-779f-bf45-498a5838d1b5, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-12-01, verdict: changes, open: "timing delta: ZJIT cohort and whole-request sentence approved; YJIT ips −1.5% nonblocking (note text adopted verbatim); body micro must come from a gated upstream-bench --ips run, not ungated native runs"}
  - {reviewer: thermos-sol, orb: T-01a22e31-5b50-779f-bf45-498a5838d1b5, head: "b7c28a0972fae82dc9b2cad791f10a413ed03c0d", date: 2026-12-01, verdict: approve, open: "final body and receipts at b246b319: gated micro +56.75%, A/A 0.30%, all 15 windows flat; body lines match raw; no remaining must-fixes or nits"}
  - {reviewer: opus, orb: T-01a23045-51ec-7141-bcdf-11dbf2f83678, head: "6f19837d40b94bcd50b1f6d306bc6910982cb768", date: 2026-12-01, verdict: approve, open: "test delta and reply: keep the assertion, drop the subprocess test; mutants rerun identical; M4 fails only the kept assertion in the full actionview suite; nits not applied: trailing blank line in commit message (not shown on GitHub, would change the reviewed SHA), optional reply wording"}
  - {reviewer: thermos-sol, orb: T-01a23045-4789-7398-9490-cad7d34be0f3, head: "6f19837d40b94bcd50b1f6d306bc6910982cb768", date: 2026-12-01, verdict: approve, open: "test delta and reply approved; mutant matrix with old, candidate and original tests reproduced; template suite 2986 runs green; cold-load probes equal on main and head; nit not applied: reply could drop 'only test' (opus verified the claim for actionview)"}
  - {reviewer: opus, orb: T-01a19978-214a-7547-8319-0117b72a0dc7, head: "6f19837d40b94bcd50b1f6d306bc6910982cb768", date: 2026-12-01, verdict: changes, open: "body only, its replacement text posted verbatim: client sentence (curl, Net::HTTP, fetch() send */* by default, accept-clients) and minimal-action wording adopted verbatim from its changes; dropped about 5.6 µs (conflicts with the 1.8 µs micro)"}
  - {reviewer: thomas, head: "6f19837d40b94bcd50b1f6d306bc6910982cb768", date: 2026-12-01, verdict: approve, open: "asked to weaken the client sentence and push after one review"}
---

# Validate only the requested formats when expanding */*

`LookupContext#formats=` expands `*/*` to the default formats and then validates every value. With Rails' normal defaults, this checks all 36 registered MIME symbols before rendering. This applies when the negotiated formats include `*/*`, as for clients that send `Accept: */*` by default (curl, `Net::HTTP`, `fetch()`) and for browser requests with the 8.2 `strict_accept_header` default.

Validate the caller's formats before adding the defaults. Action Dispatch keeps its own default list in sync with the MIME registry. As with `nil` and `[]`, expanding `*/*` now uses custom defaults without validating them; explicit formats are still checked, with the same error message.

```ruby
require "bundler/inline"
gemfile do
  source "https://rubygems.org"
  gem "rails", path: ENV.fetch("RAILS")
  gem "benchmark-ips"
end
require "action_controller"
require "action_view"
ActionView::Base

lookup_context = ActionView::LookupContext.new([])
Benchmark.ips do |x|
  x.report('formats = ["*/*"]') { lookup_context.formats = ["*/*"] }
end
```

Ruby 4.0.10 with YJIT, best of 5:

```
main:         formats = ["*/*"]    195.428k (± 6.7%) i/s    (5.12 μs/i)
this change:  formats = ["*/*"]    305.878k (± 6.3%) i/s    (3.27 μs/i)
```

A whole request with `Accept: */*` to a minimal API action (a small JSON hash, no database) takes 1.9% less time with ZJIT on Ruby master and 2.3% fewer instructions with YJIT on Ruby 4.0.10. The saving is a fixed cost per request, so it is a smaller share for actions that do more work.

## For Thomas

Before: `self.formats = ["*/*"]` (what every rendering controller does for `Accept: */*`) became a 36-element Array of every registered MIME symbol, and `Template.validate_formats` checked each one with `Mime::Mimes#valid_symbols?`. After: the requested formats (without `*/*`) are de-duplicated and validated first, as on main. The defaults are then appended and the list de-duplicated again, giving the same Array for registered formats. The defaults are read before validating, as main read them, so a lookup context built before `ActionView::Base` loads still gets the MIME validator installed first. Safe because Action Dispatch's defaults are `Mime.symbols`; what behaves differently is a custom `ActionView::Base.default_formats` holding a symbol the registry no longer has, which main rejects on `*/*` and now passes through, as `nil` and `[]` already did.
