---
id: RDX2
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: indexing, call nodes
reviewer: 
branch: index-call-shorthand
head: "781273beac"
base: main
built_on: "b5f102a2"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "constants, methods and blocks passed through the call shorthand foo.(arg) get references; affects go to definition, find references and dead code for every rubydex user"
rank:
risky: false
state: ready
pr: 1112
note: "2026-12-29: pushed 781273beac: one message_loc fallback replaces the redundant branch; title now 'Index the call shorthand foo.(arg)'. The title edit on GitHub is still pending: the orb login gets HTTP 403 and GH_TOKEN is invalid. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Round 2 (2026-11-30): both approve 384da575ea and the body; pushed to the PR branch and body updated 2026-11-30. Round 1 (2026-11-30): both approve the code. Next head 384da575ea is the reviewed tree without the Amp trailer (pushed as index-call-shorthand-next); it and the new body need a confirm from both before the push and body edit. Opened 2026-11-30T09:10:15Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming index_call_shorthand_references that change rust/rubydex/src/indexing/ruby_indexer.rs, rust/rubydex/src/indexing/ruby_indexer_tests.rs, rust/rubydex/src/operation/ruby_builder.rs"], hits: []}
evidence: [bench/upstream/rubydex_reviews/round2]
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "15d57e6e2d", date: 2026-11-30, verdict: approve, open: "code approved; known trailer and private sentence to go; replacement body proposed; independent of #1091"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "15d57e6e2d", date: 2026-11-30, verdict: approve, open: "code and replacement body approved; 6 call references added on the corpus, nothing else"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "384da575ea", date: 2026-11-30, verdict: approve, open: "code and body; tree equals 15d57e6e2d; corpus +6 method references only"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "384da575ea", date: 2026-11-30, verdict: approve, open: "code and body verbatim; 3,355-file corpus +35 call +1 decode references only"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "781273beac", date: 2026-12-29, verdict: approve, open: "GPT-6.3 Astra; code, title, body and commit message"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "781273beac", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Index the call shorthand foo.(arg)

Prism represents `handler.(VALUE)` as a call to `call` without a message location. The visitors returned before visiting the receiver, arguments and block, so constants used there could look unused.

This uses the call operator location when the message location is absent, as incomplete calls already do. Both indexing backends now visit the call normally and record its method reference at the operator. Calls with an explicit message keep their locations.

## For Thomas

Body as opened (replaced by the text above once both reviewers confirm it):

> Prism names the call shorthand `foo.(arg)` `call` but gives it no message location. `visit_call_node` returned early when `message_loc` was missing, so the receiver, arguments and block were never visited. Constants passed this way, such as `add.(format_code: PCT)`, had no references and showed up as dead code candidates.
>
> This falls back to the call operator location, as incomplete calls like `Foo.` already do, which also records the `call` method reference. Applied to both the indexer and the operation builder.
>
> On a Rails app with ~3,000 indexed files this removed 7 false dead code candidates.
