---
id: RDX9
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: incremental resolution, invalidation
reviewer:
branch: reopen-duplicate-references
head: "4b3c9e750f"
base: main
built_on: "c7d71c99fc"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "reopening a namespace in another document and resolving again no longer adds references sharing a name twice: debug builds stop aborting (declaration.rs:160), release builds stop listing duplicate references that grow with each reopen and stale reference IDs whose #location raises after the document is deleted"
evidence: [bench/upstream/rubydex_census/panic, bench/upstream/rubydex_reviews/round8]
rank: 1
risky: false
state: ready
pr: 1119
note: "Found by the Rails add-on census (2026-11-30): RubydexRails.apply re-resolves after adding documents; with locked gems indexed, rake's backtrace.rb (SUPPRESSED_PATHS_RE referenced twice in module Rake) plus a document reopening Rake aborts. Minimal repro needs two same-named references in one scope, a later document reopening the namespace, and a second resolve; one resolve over the same documents is fine. Merge-tree clean with #1101, #1102, #1091 and our open PRs; conflicts with #1096 (adds a loop above the changed line; same bug there). The bug reproduces on #1102's head. On #1102 the regression test needs an order_dependent(Perturbation::Kinds, ...) annotation because #1102's reorder check rejects the first resolve (two references sharing a name); record only, not for #1102. No upstream issue found. Astra round 8 found three incremental bugs that exist on base too and are not fixed by RDX9 (leads, not blockers): (1) a reopen followed by deleting the defining document before resolving keeps an orphan Foo::A (defs.rb 'module Foo; A = 1; end', refs.rb 'module Foo; A; A; end', resolve, index reopen.rb 'module Foo; end', delete defs.rb, resolve); (2) the same for a qualified or unresolved namespace (Foo::Missing, family4-seed4 step 11); (3) reindexing refs.rb in 'class Foo; include M; A; A; end' + 'class Foo; include N; end' keeps both A on M::A where a fresh resolve picks N::A. Full sequences in rdx9-mismatches.json."
ownership: {date: 2026-11-30, checked: ["gh search issues/prs Shopify/rubydex 'Cannot add the same exact reference' and 'duplicate reference'", "open PRs touching unresolve_dependent_references / unresolve_reference in rust/rubydex/src/model/graph.rs"], hits: ["#1096 touches the same function (adds ConstantReceiverDefinition loop)"]}
passes:
  - {reviewer: astra, orb: "T-01a22dad-e0f0-7571-a2c1-9385636184e0", head: "21062e5971", date: 2026-11-30, verdict: approve, open: "code and exact title/body approved; commit-message nit 'It unresolved them one by one' -> 'It processed them one by one', re-review the amended SHA; differential probe 240 randomized + 5 directed sequences, 6,393 fresh-vs-incremental checkpoints: base 3,385 mismatches, head 169, every head mismatch also on base; three pre-existing incremental leads recorded in note"}
  - {reviewer: thermos-sol, orb: "T-01a22dad-c31c-717d-83e1-8446a93b347f", head: "21062e5971", date: 2026-11-30, verdict: approve, open: "code, title/body and commit message approved, no findings; 7 targeted + 128 randomized incremental sequences, 3,371 checkpoints per pin: base 1,318 mismatches, head 44, all also on base; head 4b3c9e750f is a message-only amend (same tree) for Astra's nit, both asked to confirm"}
  - {reviewer: astra, orb: "T-01a22dad-e0f0-7571-a2c1-9385636184e0", head: "4b3c9e750f", date: 2026-11-30, verdict: approve, open: "message-only amend confirmed: tree 7f7521b18c identical to 21062e5971, empty diff, same parent; nit fixed; title/body approval unchanged; checks not rerun for the identical tree"}
  - {reviewer: thermos-sol, orb: "T-01a22dad-c31c-717d-83e1-8446a93b347f", head: "4b3c9e750f", date: 2026-11-30, verdict: approve, open: "message-only amend confirmed: identical tree, empty diff, same base parent; no new findings; title/body and prior checks/probe apply"}
---

# Detach every reference sharing a name when unresolving dependents

After a namespace is reopened in another document, resolving again adds a constant's references a second time when several references share the same name. Debug builds hit the "Cannot add the same exact reference to a declaration twice" assertion. In release builds the declaration lists the duplicates, gains more with each reopen, and keeps the IDs of references that no longer exist after the referencing document is deleted.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", <<~RUBY, "ruby")
  module Foo
    A = 1
    A
    A
  end
RUBY
graph.resolve

graph.index_source("file:///reopen.rb", "module Foo; end\n", "ruby")
graph.resolve
```

`unresolve_dependent_references` detached each reference through `unresolve_reference`, which only removes it from the declaration when it is the one that unresolves the shared name, so only the first reference was removed. This change reads the old declaration once and detaches every reference from it.
