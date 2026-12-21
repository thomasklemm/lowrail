---
id: RM1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Relation::WhereClause
reviewer: "rafaelfranca / byroot / kamipo"
branch: thomasklemm/ar-merger-fast-path
thread: T-01a29994-2cd0-70c0-af4c-ff3920082488
head: "9c8e90093dfdc76c6f2c316370b42cf8633d0d62"
base: main
built_on: "4f118f79db9dd935c3bb722abc7a4356b4591e85"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Merging scopes without HAVING saves an array and a clause. where.merge(where): 11 to 9 objects, 3.4% less time on 4.0.10 YJIT and 3.5% less on master ZJIT. Only the right side having both WHERE and HAVING costs 1.0% on 4.0.10 ZJIT. No app-level claim."
evidence: [bench/upstream/rm1/clauses/README.md, bench/upstream/rm1/clauses/raw.tar.gz, bench/upstream/rm1/clauses/probe.rb]
rank:
risky: false
pr: 60806
state: merged
note: "2026-12-21: Replaced 9e559327 after the probe found order, mutation and extension differences. Only the shared empty pair bypasses union. SQLite 10,977 runs, 61 skips, no errors or failures. Opus reviewed the squash independently of Astra. Thomas authorized one squash if still unreviewed; no comments or reviews at push."
ownership: {date: 2026-12-21, checked: ["open PRs naming merge that change activerecord/lib/active_record/relation/where_clause.rb"], hits: ["names merge, changes its file (347 open PRs name it): rails/rails#60171 (PR, open, bk-az): Add `_as` to give association joins a table alias"]}
passes:
  - {reviewer: thermos, head: "271559961b1d009fb4475f33595c51adce3cce69", date: 2026-12-21, verdict: approve, open: "verified unscope/extending ordering, disjointness of 11 NORMAL_VALUE_BANG_METHODS, no-op of 7 helpers when values.empty?, empty WhereClause#merge, and UnmodifiableRelation"}
  - {reviewer: thomas, head: "271559961b1d009fb4475f33595c51adce3cce69", date: 2026-12-21, verdict: approve, open: "approved evaluating, reviewing, and opening winning PRs in chat 2026-12-21"}
  - {reviewer: opus, orb: T-01a299a8-8ee4-7134-9787-c933d96ea914, head: "9c8e90093dfdc76c6f2c316370b42cf8633d0d62", date: 2026-12-21, verdict: approve, open: "Checked both callers, independent probe, identical 2,220 cases, raw object counts, commit, title and body. Confirmed after the right-only timing result."}
  - {reviewer: thomas, head: "9c8e90093dfdc76c6f2c316370b42cf8633d0d62", date: 2026-12-21, verdict: approve, open: "Specific authorization via coordinator for the Opus-approved squash, title and body if no feedback yet."}
---

# Reuse the shared empty clause when merging relations

Merging two relations with `where` conditions also merges their `having` clauses. When neither relation has a `having` clause, this builds an empty array and a `WhereClause` only to discard them.

Reuse the default empty clause when both sides are that same object. If just one side is empty, the union still removes duplicate predicates from the other side.

| Objects allocated per merge with YJIT | Before | After |
| --- | ---: | ---: |
| `where.merge(where)` | 11 | 9 |
| `where.merge(all)` | 9 | 7 |
