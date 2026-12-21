---
id: PB1
thread: T-01a29994-4814-72fa-88f6-bc86e935b5aa
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, PredicateBuilder
reviewer: "rafaelfranca / byroot / kamipo"
branch: thomasklemm/ar-predicate-builder-each
head: "4dcb9074fce367a4128973695000bcd8a697e965"
base: main
built_on: "36738ab77f7109e2a878470c2e5090e29d31a239"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Hash conditions in Active Record where. On Ruby 4.0.10 interpreter allocations in expand_from_hash drop from 6 to 4 objects for one key and 10 to 7 for two. Instructions and timing in the record cover the prior variant only."
evidence: [bench/upstream/pb1/ruby, bench/upstream/pb1/recheck, bench/upstream/pb1/2026-12-21]
rank:
risky: false
pr: 60807
state: closed
note: >-
  Closed by rafaelfranca on 2026-12-21 at 21:19 UTC, superseded by https://github.com/ruby/ruby/pull/21021.
  “Every Rails-side variant we tried either changes behavior (for example, it skips an overridden `flat_map` on a `HashWithIndifferentAccess` subclass, which changes predicate order) or adds a fair amount of code, so I'd rather fix this in Ruby”
  (https://github.com/rails/rails/pull/60807#issuecomment-7926917569).
  Our differential covered stock hashes and an overridden `each`, but never a subclass overriding `flat_map`.
  The helper called `each` directly and bypassed that override.
ownership: {date: 2026-12-21, checked: ["open PRs naming expand_from_hash that change activerecord/lib/active_record/relation/predicate_builder.rb"], hits: []}
passes:
  - {reviewer: thermos, head: "345cb510db3b0f9b754cb3be1c100033c9ae41ce", date: 2026-12-21, verdict: approve, open: "verified 18 differential cases for Array.try_convert vs flat_map_i, BasicObject, to_ary, through_reflection?, and all expand_from_hash branches"}
  - {reviewer: thomas, head: "345cb510db3b0f9b754cb3be1c100033c9ae41ce", date: 2026-12-21, verdict: approve, open: "approved evaluating, reviewing, and opening winning PRs in chat 2026-12-21"}
  - {reviewer: opus, orb: T-01a2999d-de6f-7096-a07e-8f0c27cf89b4, head: "5b8929ba6730f1de5bb22ab07113c6d4df2ac911", date: 2026-12-21, verdict: approve, open: "Withdrew the request to drop nil after reproducing loss of the author condition. Approved identical patch on the fresh base."}
  - {reviewer: opus, orb: T-01a2999d-de6f-7096-a07e-8f0c27cf89b4, head: "05f3cbca480f1040c0ca90bc048f6c286c047dfb", date: 2026-12-21, verdict: approve, open: "Confirmed code, message, title and body. Checked interpreter logs, probes and SQLite receipts; reproduced the SQL boundary independently."}
  - {reviewer: thomas, head: "05f3cbca480f1040c0ca90bc048f6c286c047dfb", date: 2026-12-21, verdict: approve, open: "Authorized this squash after review only if no GitHub feedback, checked immediately before the leased push."}
  - {reviewer: opus, orb: T-01a2999d-de6f-7096-a07e-8f0c27cf89b4, head: "4dcb9074fce367a4128973695000bcd8a697e965", date: 2026-12-21, verdict: approve, open: "Confirmed the one-line removal, shortened message, stock hash differential, SQLite and allocation receipts, unchanged title and body."}
  - {reviewer: thomas, head: "4dcb9074fce367a4128973695000bcd8a697e965", date: 2026-12-21, verdict: approve, open: "Authorized one further leased update from 05f3cbc for this decision. No comments, reviews or inline comments immediately before push."}
---

# Avoid allocating key-value pairs when building predicates

For `Post.where(published: true)`, `Enumerable#flat_map` allocates a `[key, value]` array just to pass the pair to the block. `Hash#each` can yield the key and value directly.

The new helper uses `Array.try_convert` to keep `flat_map`’s one-level expansion, including predicates returned by custom handlers.

Objects allocated per call to `PredicateBuilder#expand_from_hash` on Ruby 4.0.10 (interpreter):

| Conditions | Before | After |
| --- | ---: | ---: |
| `published: true` | 6 | 4 |
| `published: true, author_id: 1` | 10 | 7 |
