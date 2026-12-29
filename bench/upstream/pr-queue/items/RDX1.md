---
id: RDX1
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: query, dead code candidates
reviewer: 
branch: exclude-anonymous-dead-code
head: "81249424fe"
base: main
built_on: "b5f102a2"
tracker: ["Shopify/rubydex#801"]
depends_on: []
stacked_on:
alternative_of:
impact: "dead_code_candidates no longer lists Class.new/Module.new namespaces that no code can name; every rubydex dead-code user (rdx dead_code, MCP tool)"
rank:
risky: false
state: ready
pr: 1111
note: "2026-12-29: pushed 81249424fe: comment dropped, test covers a named constant inside the block. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Pushed to the PR branch with the approved body 2026-11-30. Round 3: both approve 8a760149c4 and the body. Round 2 (2026-11-30): text only; 8a760149c4 has the same tree with Astra's commit text, body replaced. Needs a round-3 confirm of head and body. Closed by accident 2026-11-30 09:52 UTC (a merged PR in a private repository referenced it); reopened the same day at Thomas's request, head unchanged. Trailer-free head with identical tree built as exclude-anonymous-dead-code-next 21f91245bb; the round-1 text findings need a new body and commit message if it is reopened.  Opened 2026-11-30T09:10:13Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming dead_code_candidates, dead_code_candidates_excludes_anonymous_namespaces, helper that change rust/rubydex/src/query.rs","Shopify/rubydex#801 and what references it"], hits: ["tracker: Shopify/rubydex#801 (open): Move anonymous class/module detection from indexer to resolver"]}
evidence: [bench/upstream/rubydex_reviews/round2, bench/upstream/rubydex_reviews/round3]
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "23976c4a1e", date: 2026-11-30, verdict: changes, open: "text only: commit 'always' and body 'every one' are false (Module.new { extend self } is referenced on base); code and suffix check sound, no better anonymous flag; #801 is separate; no #1091 sentence"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "23976c4a1e", date: 2026-11-30, verdict: changes, open: "text only, same counterexample; 1,392 anonymous candidates removed across 3,501 Rails files, nothing else"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "21f91245bb", date: 2026-11-30, verdict: changes, open: "text only: commit 'always' false (Module.new { extend self } is referenced), body 'most' unverified; tree equals 23976c4a1e; corpus -52 candidates only"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "21f91245bb", date: 2026-11-30, verdict: changes, open: "text only: commit 'always' false; replacement commit text and body given; tree equals 23976c4a1e; Rails corpus -43 candidates only"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "8a760149c4", date: 2026-11-30, verdict: approve, open: "head, commit and body; tree identical, corpus -52 anonymous candidates only"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "8a760149c4", date: 2026-11-30, verdict: approve, open: "head and body; tree identical"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "81249424fe", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; code, title, body and commit message"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "81249424fe", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Exclude anonymous namespaces from dead code candidates

`Class.new` and `Module.new` without a constant get synthetic declarations named after their location. Code can't refer to those names, so anonymous classes and modules can appear in `dead_code_candidates` even when they are used.

This excludes the anonymous declarations themselves from that query. Named constants declared inside an anonymous class or module block are still candidates, and indexing and resolution are unchanged.

## For Thomas

Body as opened (replaced by the text above once both reviewers confirm it):

> `Class.new` and `Module.new` without a constant are indexed as `<uri>:<offset><anonymous>` declarations. Nothing can reference them by name, so `dead_code_candidates` reported every one of them. This skips declarations with an anonymous name.
>
> On a Rails app with ~3,000 indexed files this removed 5 candidates, such as `Rack::Request.prepend(Module.new { ... })` in initializers.
