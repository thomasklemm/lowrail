---
id: RDX19
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: constant resolution
reviewer: vinistock
thread: T-01a2d33a-efe8-76fe-97d2-95f4c5c3f9a1
branch: retry-unresolved-constant-references
head: "cbacb86eea"
base: main
built_on: "308ea86fdf"
introduced_by: 906
tracker: [Shopify/rubydex#1117]
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #906","open PRs naming resolving_reference_to_member_of_implicit_namespace that change rust/rubydex/src/resolution.rs, rust/rubydex/src/resolution_tests.rs","Shopify/rubydex#1117 and what references it"], hits: ["tracker: Shopify/rubydex#1117 (open): Constant read stays unresolved inside a deeper compact namespace","references Shopify/rubydex#1117: Shopify/rubydex#1101 (PR, open, vinistock): Check that resolution does not depend on the order of its units"]}
depends_on: [RDX9]
stacked_on:
alternative_of:
impact: "a constant below a namespace that only compact definitions create resolves from nested modules and classes too, and is no longer listed as dead code"
evidence: [bench/upstream/rubydex_census/rdx19, bench/upstream/rubydex_census/rdx19/callgrind-2027-01-01.tar.xz]
rank: 2
risky: true
contributing: "CONTRIBUTING: tests, clippy, rustfmt and rubocop; no CHANGELOG or sign-off asked. No PR template, no rule about AI (AGENTS.md has instructions for agents). CLA check on the PR"
ci: {head: "cbacb86eea", ran: ["bundle exec rake lint", "bundle exec rake compile", "bundle exec rdx lint", "bundle exec rake cargo_test", "bundle exec rake test", "fork CI on Ruby 3.3, 3.4 and 4.0 on Ubuntu, macOS and Windows, lint, memleak and the top 100 gems: green (https://github.com/thomasklemm/rubydex/actions/runs/53214750200)"], skipped: ["license check: not run locally"]}
state: held
pr:
note: "2027-01-01: held by the coordinator until RDX9 (1119) has merged and the direction of 1101 and 1102 is clear; then ask Thomas. The body is longer than our limit because it names what gets worse. Opens after RDX9 (1119), because it newly reaches the assertion fixed there. Needs a decision before it opens: vinistock's drafts 1101 and 1102 rework this loop, DECISIONS says not to build in code a maintainer is reworking, and docs/upstream/rubydex-plan.md said to wait for 1102. Thomas asked for the fix on 2027-01-01. Unlike RDX6 it removes order dependence on 1101 instead of moving it, but whoever merges second has to drop about 290 order_dependent records there."
passes:
  - {reviewer: astra, orb: "TU-035P2eTkFZK4ZC0lzStdr7", head: "d609e08864", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra; a class two levels deep below an implicit superclass loses reads, and one edit reaches the assertion 1119 fixes. Both reproduced"}
  - {reviewer: astra, orb: "TU-035P2eTkFZK4ZC0lzStdr7", head: "d5500f313b", date: 2027-01-01, verdict: nits, open: "GPT-6.3 Astra; withdraws the superclass blocker. Wording of the doc comment and body, adopted in cbacb86eea"}
  - {reviewer: astra, orb: "TU-035P2eTkFZK4ZC0lzStdr7", head: "cbacb86eea", date: 2027-01-01, verdict: approve, open: "GPT-6.3 Astra; head and text. Opens only after 1119"}
  - {reviewer: astra, orb: "TU-035P3GDNHGxcByLc6j4Axd", head: "cbacb86eea", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra, second reviewer in place of Gemini 4 Neon, which could not run; four cases with a wrong or stale result, all reproduced, all the same on main with explicit namespaces"}
  - {reviewer: astra, orb: "TU-035P2eTkFZK4ZC0lzStdr7", head: "cbacb86eea", date: 2027-01-01, verdict: approve, open: "GPT-6.3 Astra; code again after those cases, wording of the body adopted"}
  - {reviewer: astra, orb: "TU-035P3GDNHGxcByLc6j4Axd", head: "cbacb86eea", date: 2027-01-01, verdict: nits, open: "GPT-6.3 Astra, second reviewer; withdraws its blockers, would merge after 1119. Its wording of the body adopted"}
---

# Retry unresolved constant references while resolution makes progress

A constant read can stay unresolved when its namespace exists only through a compact definition:

```ruby
# a.rb
module Top::X
  Z = 1
end

# b.rb
module A::B::C
  Top::X::Z
end
```

In the first pass, `module Top::X` waits for the ancestors of `Object`. Looking up `Top` in b.rb finishes computing those ancestors but finds no `Top`, so the reference is left for the next `resolve` call. The second pass creates `Top`, too late for b.rb, and `Top::X::Z` is listed as a dead code candidate.

Keep unresolved constant references in the queue until a pass makes no progress. Each reference that still doesn't resolve is retried once per subsequent pass. Callgrind counted about 1% to 6% more instructions in resolution on Rails, Mastodon, GitLab and Discourse.

Retrying can also expose existing lookup errors sooner, such as a qualified path falling back to a top-level constant (#1110) or a lookup missing an included module whose alias target wasn't ready. After an edit, a reference can also keep pointing to a shadowed or deleted constant.

There is a trade-off when a superclass `Client` is known only from `module Client::Config`. Inside two nested modules, `class Adapter < Client` can now resolve its superclass to that implicit namespace. Its ancestor chain then ends before `Object`, so reads such as `Client::Config` or `Auth::Token` can stop resolving when their namespaces are implicit. With one enclosing module, these examples already fail on main.

Fixes #1117
