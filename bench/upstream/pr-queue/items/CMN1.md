---
id: CMN1
repo: rails/rails
kind: fix
area: Active Support Redis and Memcached multi reads
branch: thomasklemm/cache-multi-key-pairs
head: "05eee6eac422329f0e56f81279944a402c9f8676"
base: main
built_on: "f5cdb4851069c33345738218611ffc133370deb1"
introduced_by: 57004
thread: T-01a2c7cc-c9e2-74e0-b878-a709c840b33e
evidence: [bench/upstream/cmn1, docs/upstream/rails-82-differential.md]
impact: "Two distinct objects sharing a cache key can turn a hit into a remote write on Rails 8.2. Default Redis regressed without LocalCache in 57004. Warm hits and the redis: option regressed in 60918. Memcached already missed cold on 8.1.4.1. No census caller confirmed."
contributing: "Rails CONTRIBUTING and template: one change, explain why, failing regression test, no CHANGELOG for minor bug fixes, ready PR only."
ci: {head: "05eee6eac422329f0e56f81279944a402c9f8676", ran: ["Ruby 4.1.0, cache tests seed 6432 with a focused bundle, Redis and Memcached", "rubocop on changed files", "shared_key.rb, versions.rb, neighbors.rb, collection.rb and probe.rb with fixed, interpreter, YJIT and ZJIT"], skipped: ["full Rails bundle and CI matrix"]}
state: ready
pr: 61244
note: "Private apps can plausibly hit this. Shared test fails in five of seven configurations on base without LocalCache. Rechecked both introducing commits and their parents. Assumes stable keys: probe.rb buffer shows the last value twice on unnamespaced Redis if cache_key mutates a prior key, as on 8.1.4.1."
ownership: {date: 2026-12-30, checked: ["read_multi normalized, same key, fetch_multi duplicate; recent Redis store changes"], hits: ["59145 optimizes normalization but still maps a key to one name"]}
neighbors: >-
  Checked both introducing diffs and searched all Rails framework libraries for multi reads and normalized key indexes.
  Action View collection caching rerenders the first card and overwrites its cached partial on Redis and Memcached;
  the same lines fix it (collection.rb). Memory, File and locally cached Null already return both hits. Null outside
  LocalCache always misses. On main write_multi keeps the last value for the one physical key, and delete_multi
  clears both names and counts one deletion (zero for Null). Redis 8.1.4.1 can retain a local value after deletion
  even with one name; main already clears it (neighbors.rb). CVW1 tracks a separate pending write issue.
versions: >-
  With only old cached, fetch_multi(old, current, &:title) recomputes new and the reverse hits old on main
  and the fork across all three adapters. With current cached, the last version likewise decides. Plain zip
  returned stale content with old first. Accepted difference with versioning off and both timestamped keys
  cached: read_multi(current, old, old.cache_key) returns old for the equal records instead of new. Main
  already returns old without the string alias. No caller found for that mix.
passes:
  - {reviewer: opus, orb: TU-035NlGTnR5168vXqvur2gi, head: "3b98abadbd1643ae2b2bf82e07dc809fe837a579", date: 2026-12-30, verdict: changes, open: "Remove the shared Store helper."}
  - {reviewer: opus, orb: TU-035NlGTnR5168vXqvur2gi, head: "c287f01625573cae8cf07e8a06aea6b7b81e47f0", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified the inline version, including reused Redis key buffers and custom unary minus."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "90380f53cdd22b5eea7577e1c50088937d27f9b3", date: 2026-12-30, verdict: changes, open: "Equal records with different versions can return stale content."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "faecac21a63ecde7e92be550d798e0d449f79e4b", date: 2026-12-30, verdict: changes, open: "Expiration between version checks can keep a stale hit."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "7a00cc9c709bc59f6713d85079d1d181a00e8ac9", date: 2026-12-30, verdict: approve, open: "Confirmed expiry and last-version behavior for a shared key."}
  - {reviewer: opus, orb: TU-035NlrKYDGo5hV9SpTKOyJ, head: "7a00cc9c709bc59f6713d85079d1d181a00e8ac9", date: 2026-12-30, verdict: changes, open: "Deleting on a miss can overwrite the current record when versioning is off."}
  - {reviewer: opus, orb: TU-035NlrKYDGo5hV9SpTKOyJ, head: "58581578e0f232d40c9e1017e12ea0fe70747842", date: 2026-12-30, verdict: approve, open: "Suggested inlining the helper."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "58581578e0f232d40c9e1017e12ea0fe70747842", date: 2026-12-30, verdict: changes, open: "Mixed string and record aliases can select the old record's value."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "224ef4d1defecda792e910fc2b11c0d779666df6", date: 2026-12-30, verdict: approve, open: "No blockers. Preserved existing hits including mixed aliases, expiry and both version orders."}
  - {reviewer: opus, orb: TU-035NlrKYDGo5hV9SpTKOyJ, head: "224ef4d1defecda792e910fc2b11c0d779666df6", date: 2026-12-30, verdict: changes, open: "Remove the helper for ambiguous mixed aliases. No lost parent hits."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "0f210418c10fecf3da105d4beed7a6d709954a1d", date: 2026-12-30, verdict: changes, open: "Plain zip kept a stale version."}
  - {reviewer: opus, orb: TU-035NlrKYDGo5hV9SpTKOyJ, head: "0f210418c10fecf3da105d4beed7a6d709954a1d", date: 2026-12-30, verdict: approve, open: "Code only. Flagged version precedence and the separate pending write issue."}
  - {reviewer: astra, orb: TU-035NlrXpKx1jMJHLNNILD2, head: "05eee6eac422329f0e56f81279944a402c9f8676", date: 2026-12-30, verdict: approve, open: "No additional blockers. Checked version order, expiry and distinct aliases."}
  - {reviewer: opus, orb: TU-035NlrKYDGo5hV9SpTKOyJ, head: "05eee6eac422329f0e56f81279944a402c9f8676", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified the rendering example, both version orders and the regression boundaries. No blockers."}
  - {reviewer: thomas, head: "05eee6eac422329f0e56f81279944a402c9f8676", date: 2026-12-30, verdict: approve, open: "saw the rendering example, who can hit it, the accepted difference, the commit link and the recommendation; told us to go with it"}
---

# Keep cache hits for objects that share a cache key

Rendering a cached collection can overwrite a partial that's already in the cache. `fetch_multi` can also run the block on a hit.

Take `Card = Struct.new(:cache_key, :title)` and `_card.html.erb` containing `<%= card.title %>`. Give two cards the same key and titles `First` and `Second`. With `cached: true`, render `[second]`, `[first, second]`, then `[second]`. Redis and Memcached return `Second`, `FirstSecond`, `First`.

On 8.1.4.1 Redis returns `Second`, `SecondSecond`, `Second`. Memcached already misses unless a single read warmed the local cache. Default Redis regressed in #57004, warm local hits and the `redis:` option in #60918.

Index by key and name so both objects keep their hit while each key is still fetched once. One result changes: with cache versioning off, `read_multi(current, old, old.cache_key)` now returns the old entry for both records, because they're equal as Hash keys.
