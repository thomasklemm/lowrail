---
id: CRM1
repo: rails/rails
kind: fix
area: Active Support raw multi reads with LocalCache
branch: thomasklemm/raw-multi-local-cache
head: "732182701056997db7f07bdb97b875fa17c20e30"
base: main
built_on: "5f783cccf3432b64b3d73ab069cd7e0d586bd176"
introduced_by: 60918
thread: T-01a2c7cc-c9e2-74e0-b878-a709c840b33e
evidence: [bench/upstream/crm1, docs/upstream/rails-82-differential.md]
impact: "Editing a raw read_multi or fetch_multi result can change later local reads on Redis and Memcached. Cold hits regressed on 8.2. No census caller established."
contributing: "Rails CONTRIBUTING and template: one change, explain why, failing regression test, no CHANGELOG for minor bug fixes, ready PR only."
ci: {head: "732182701056997db7f07bdb97b875fa17c20e30", ran: ["Ruby 4.1.0, cache tests seed 6432 with a focused bundle, Redis and Memcached: 2358 runs, no failures, errors or skips", "rubocop on changed files", "probe.rb fixed, interpreter, YJIT and ZJIT"], skipped: ["full Rails bundle and CI matrix"]}
state: held
pr:
note: "2026-12-30, evening, coordinator: recommended NOT to open. Single raw reads already share their string with the local cache on 8.1, so a read followed by an edit gives 7x there too; the fix would make multi reads differ from single reads. The shared test fails in all five configurations on base. Copying warm hits too makes isolation independent of cache state. Single reads unchanged. Hold for Thomas. Neon omitted by request."
ownership: {date: 2026-12-30, checked: ["Rails raw read_multi mutation and LocalCache changes"], hits: ["60918 populates LocalCache without discussing mutable raw results"]}
passes:
  - {reviewer: opus, orb: TU-035NlRg5HpFfYHRHFigBA8, head: "732182701056997db7f07bdb97b875fa17c20e30", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified cold and warm hits, misses, single reads and non-raw values."}
---

# Keep raw multi reads from changing the local cache

On Rails 8.1, if `read_multi` fetches a raw string from Redis or Memcached, editing that string leaves the next local read alone. On main the local cache keeps the same string the caller gets back, so the next read sees the edit.

Return a copy for raw multi reads when the local cache is active. This also isolates warm hits and `fetch_multi` results. Single reads stay as they are.
