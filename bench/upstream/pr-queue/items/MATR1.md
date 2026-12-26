---
id: MATR1
repo: mastodon/mastodon
kind: perf
area: Status#local?, Status#reply?, AccountStat and StatusStat counters (attributes['x'] reads)
reviewer:
thread: T-01a230f0-c84f-7283-a21b-c52350ec9b21
branch:
head:
base: main
built_on:
depends_on: []
stacked_on:
alternative_of:
evidence: [docs/upstream/request-time-division.md, bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz]
impact: "Mastodon (census, Rails main 24b33779f4, Ruby 4.1.0 ZJIT, single-threaded Puma, TD1 route mix): ActiveRecord::AttributeMethods#attributes is 3.4% of request time, all from app code reading one column through attributes['...']: Status#local? 2.0%, Status#reply? 0.4%, AccountStat and StatusStat counters 1.0%. Each call builds the whole attribute hash (LazyIndexedAttributeSet#to_hash, casting every column). Reading the one attribute instead would save part of the 3.4%: up to about 1.9 ms of a 55.5 ms ZJIT request, ceiling from a profile taken with the http_accept_language side exits, unmeasured; per-call saving unknown until a micro runs."
rank:
risky: false
state: held
pr:
note: "2026-12-25 TD1: found, not built. POLICY BLOCKER: Mastodon's AI Contribution Policy (mastodon/.github AI_POLICY.md) bars PRs from autonomous agents and PRs 'that result from running an AI tool over the codebase to find improvements without prior context or alignment with the project', and asks for an issue or discussion first. The policy covers issues too. Per DECISIONS (restrictive AI policies) this stays held. Exactness to check before anything: for a loaded column, attributes['local'] returns the cast value like self[:local], but self[:x] raises MissingAttributeError when a select omitted the column where attributes['x'] returns nil, so a replacement must handle omitted columns too; the methods exist because these columns were added later and may be nil or missing on old rows (uri.nil? fallback, [x, 0].max), so the replacement must keep those fallbacks. Whether Rails main's LazyIndexedAttributeSet makes #attributes costlier than Rails 8.1 was not checked. Not built; held for Mastodon's AI contribution policy. Ownership: no formal ownership check (DECISIONS) has run; this item is held, not opening, and needs one before any build."
passes: []
---

# Read single attributes without building the attributes hash

`Status#local?`, `Status#reply?` and the account and status counters read one column through `attributes['...']`,
which builds and casts every attribute of the record. This reads the one attribute instead, keeping the existing
fallbacks for missing or nil columns.

## For Thomas

`Status#local?` and a few counters read one column with `attributes['local']`. That builds a hash of every
attribute of the record each time, and in our Mastodon route mix these calls take up to 3.4% of a request's time. Reading
the single attribute gives the same value for loaded columns. Mastodon does not accept contributions found by AI tools, so this is a
note for you only.
