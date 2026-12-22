---
id: AIP1
repo: rails/rails
kind: perf
area: Active Model, lazy indexed attributes
reviewer:
thread: T-01a29d5a-b43f-74ad-a606-dd76d7cd83cf
branch: thomasklemm/attribute-index-pairs
head: "c03e56c62a0b2e23445c2878713d1520119e6f36"
base: main
built_on: "e83516d0b1378f4c3dab39bc9ef173344f2a3186"
depends_on: []
stacked_on:
alternative_of:
impact: "On Ruby 4.0.10, walking five or six columns by pair priced at about 1,692 or 2,044 fewer interpreter instructions per row before building. That projects to 0.88% of the blog JSON request with 100 articles and 199 comments. Measured on this head: 65.36M to 64.84M instructions per rendered request (−0.79%, larger A/A 0.025% of base); no signal on the other five pages. A ten-row SQLite select including as_json or attributes takes 1.6% or 3.3% fewer instructions (A/A 0.02%), unchanged objects. Neither interpreter benchmark-ips nor 30 rounds on master ZJIT resolved a time change."
evidence: [bench/upstream/census15/pair-20261222.tar.xz, bench/upstream/census15/AIP1.patch, bench/upstream/census15/aip1.rb, bench/upstream/census15/reentrant.rb]
rank: 1
risky: true
state: held
pr:
note: "2026-12-22: held (Thomas). No time change was measurable, only one of six pages moved (-0.79% instructions), and keys gets longer. A smaller variant without the keys change is unbuilt and unmeasured. Local only. Unlike L6 this changes the traversal, leaving single reads alone. The two maps are internal, frozen and traversed in order; partial selections still test initialized?, and values_for_database still takes its snapshot before yielding. Active Model 1,313 tests, Active Record SQLite 10,766 (60 skips), no failures or errors. The 78 probe rows agree, normalizing only the unset sentinel address. Refresh ownership before any submission."
passes:
  - {reviewer: opus, orb: "T-01a29d7f-5768-76a9-827c-bffba74c97ee", head: "c03e56c62a0b2e23445c2878713d1520119e6f36", date: 2026-12-22, verdict: approve, open: "Opus 5.5 high. Adopted the required table introduction verbatim. Independent differential matched 82 rows, including nested indexes, aliases, partial rows and reentrant deserialization. Swapping traversal order changed 34 rows. Checked raw totals and request price. Thomas to weigh the narrow win. No Thomas pass yet."}
---

# Use the column indexes when walking lazy attributes

When `as_json` asks for a record’s attribute names, the lazy attribute set gets the names from the column map and looks each one up again to find its slot. Building a hash of attributes also looks up each slot again.

Yield the name and slot together instead. For a query with extra columns, such as `SELECT posts.*, 1 AS score`, this visits the model columns first and the extra columns last, in the same order as before.

Interpreter instructions to load ten six-column records from SQLite and build their hashes:

| | Before | After |
| --- | ---: | ---: |
| `Article.all.as_json` | 1,307,264 | 1,285,965 |
| `Article.all.map(&:attributes)` | 989,107 | 956,217 |

## For Thomas

The separate [census 15](../../../../docs/upstream/rails-main-census-2026-12-22.md) comparison of #60644 on the blog JSON PATCH was unresolved: −4.04% against 7.27% A/A. It does not measure AIP1.
