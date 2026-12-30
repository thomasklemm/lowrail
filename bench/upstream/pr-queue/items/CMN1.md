---
id: CMN1
repo: rails/rails
kind: fix
area: Active Support Redis and Memcached multi reads
branch: thomasklemm/cache-multi-names
head: "c287f01625573cae8cf07e8a06aea6b7b81e47f0"
base: main
built_on: "8fee28d6876f27db03a1cde3bf70c7f258b418bf"
introduced_by: 60918
thread: T-01a2c7cc-c9e2-74e0-b878-a709c840b33e
evidence: [bench/upstream/cmn1, docs/upstream/rails-82-differential.md]
impact: "A warm hit becomes a write on 8.2 when one call uses two names for the same key. No census caller established. Cold reads already lose aliases in some stores."
contributing: "Rails CONTRIBUTING and template: one change, explain why, failing regression test, no CHANGELOG for minor bug fixes, ready PR only."
ci: {head: "c287f01625573cae8cf07e8a06aea6b7b81e47f0", ran: ["Ruby 4.1.0, cache tests seed 6432 with a focused bundle, Redis and Memcached: 2358 runs, no failures, errors or skips", "rubocop on changed files", "probe.rb fixed, interpreter, YJIT and ZJIT"], skipped: ["full Rails bundle and CI matrix"]}
state: held
pr:
note: "2026-12-30, evening: Thomas wants wrong behaviour fixed even without a known public app, if private apps can plausibly hit it. Recommended after a rework. Wider than recorded: on Redis main reruns the block without any local cache too, for example fetch_multi with two objects that share a cache_key; 8.1 does not. Memcached does so on 8.1 already unless the local cache is warm. Read 60918, reviews and discussion: populate LocalCache on multi operations, no stated intent to drop aliases. The shared test fails in all five affected configurations on base. The earlier differential has the parent comparison and independent review. Hold for Thomas. Neon omitted by request."
ownership: {date: 2026-12-30, checked: ["read_multi normalized, same key, fetch_multi duplicate; recent Redis store changes"], hits: ["59145 optimizes normalization but still maps a key to one name"]}
passes:
  - {reviewer: opus, orb: TU-035NlGTnR5168vXqvur2gi, head: "3b98abadbd1643ae2b2bf82e07dc809fe837a579", date: 2026-12-30, verdict: changes, open: "Remove the shared Store helper."}
  - {reviewer: opus, orb: TU-035NlGTnR5168vXqvur2gi, head: "c287f01625573cae8cf07e8a06aea6b7b81e47f0", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified the inline version, including reused Redis key buffers and custom unary minus."}
---

# Keep each name for a shared cache key in multi reads

With a warm local cache, `fetch_multi("city", :city)` on Redis or Memcached returns the cached value for both names on Rails 8.1. On main it runs the block for `"city"` and overwrites the cached value. The stores index names by normalized key, so only the last name survives.

Fetch each key once, then check the entry against each name's version in request order. This also keeps both names in `read_multi`.
