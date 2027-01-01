---
id: HOL2
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record ordered has_one :through in eager_load"
reviewer: astra
branch: thomasklemm/has-one-through-order-limits-per-record
head: "b495e4bec67d490ca669db780a20c88a1472c0a4"
base: main
built_on: "e74ea732ce703f13c54667a8408c4674448e9d12"
introduced_by: 61031
depends_on: [HOL1]
stacked_on: HOL1
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_offset_probe.rb, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_order_issue.rb, fixtures/corpus/rails-82-diff/patches/hol2-has-one-through-order-limits-per-record.patch, fixtures/corpus/rails-82-diff/patches/hol2-alternative-correlated-key.patch, fixtures/corpus/rails-82-diff/patches/hol2-simplified-match-one-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-29-hol2.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-29-hol2-simplified.tar.xz, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_link_sibling.rb, fixtures/corpus/rails-82-diff/patches/hol2-row-number-links.patch, fixtures/corpus/rails-82-diff/patches/hol2-row-number-links-prepared-scope.patch, bench/upstream/rails_82_assoc/runs-2027-01-01-hol2.tar.xz]
impact: "Unreleased, opt-in. Eager loading, joins and left joins of a `has_one :through` whose scope only orders, with `limits_per_record` on: the join is never split per owner, so an owner keeps an arbitrary record of the chain and paginated owners come back wrong. No released Rails version includes the option."
rank: 31
risky: false
state: superseded
note: "2027-01-01: superseded. rails/rails 61210 (kamipo, merged 2026-12-30) fixed the reported query on main; the issue's script passes on main 789de24219 and hash, Arel, SQL-string, ranked, nested, composite and offset-on-the-link shapes load what lazy loading does on SQLite, MariaDB 11.8, PostgreSQL 17 and MySQL 8.4. Left on main: on SQLite and MariaDB a picking :through association next to its link loads too many records or raises; on all four databases a condition on the link's table raises when only the association is eager loaded, which ran before 61210. Two attempts at the sibling case, neither pushed. a0519fd6ba (19 added lines in lib) broke queries main gets right: Astra and Neon both found distinct with an aliased table and schema-qualified self-joins, Astra also a raw SQL join in the scope and scopes evaluated twice, Neon an early warning; all reproduced. Astra's larger version (52 added lines in lib) fixes those except the warning, but in 40 generated seeds on SQLite 6 eager loads that are right on main raise; each has an association whose source joins posts in SQL and whose eager_load already raises alone on main. Stopped: no clean fix. 2026-12-29 15:05 UTC: a contributor asked on the issue whether it is free; answered yes and named the match_one_record attempt (comment 8189815634). We do not work on a fix. 2026-12-29: reported as rails issue 61155 (Thomas: open a PR if the simplified fix is clean, otherwise the issue; the simplified fix broke raw SQL orders and fallback_order). Script rerun from GitHub on main e74ea732ce: still fails. 2026-12-29: found by the 8.2 association differential under HOL1. Still wrong on main e74ea732ce; no open PR covers it (chaadow's 61138 changes source_type links only). Head b495e4bec6 (stacked on HOL1 61153) splits the ordered has_one :through per owner via own_limits?/partition_join. It fixes the probe shapes but Astra found, and I reproduced on SQLite, PostgreSQL and MariaDB, that it hides the link table (posts) inside the subquery: eager_load(:newest_comment, :first_post) and eager_load(:newest_comment).where.not(posts: {id: nil}) raise StatementInvalid where main runs, an outer where on posts fails, and fallback_order(id: :desc) now partitions. Do not open b495e4bec6. Astra's alternative on 987d2e2434 (correlated LIMIT 1 key match for an ordered has_one through one link to a collection; independent of HOL1) passes scope tests 93/163/96, its test fails without it, and in the probes it fixes ordered, ranked, distinct, select, explicit-join, SQL-order and link-offset shapes with sibling eager loads working and nothing newly wrong; nested through and PostgreSQL distinct stay wrong. It is a new code path behind a seven-part guard written by the reviewer, so it waits for Thomas or the coordinator to choose before adopting and re-reviewing. Coordinator decision (2026-12-29): don't adopt the alternative (seven-part guard, nested through still wrong, kamipo changing this code daily); keep both patches in the record. The body below is now an issue draft for rails/rails, not a PR body: its script, in the style of Rails' bug report template, fails on main e74ea732ce on SQLite (eager_load gives comment 1 where lazy loading and preload give 2; pluck(:id) gives [1, 1]). No open issue or PR covers it (searched limits_per_record: only 61153 and 61138). Not posted: a new issue needs Thomas's OK. 2026-12-29, one more attempt at a PR (Thomas prefers one): reusing match_one_record at index 0 for a has_one :through cuts Astra's guard to three lines and fixes ordered, ranked, distinct, select, explicit-join and link-offset shapes with sibling eager loads and outer posts conditions working, but its aliased subquery mis-reads SQL-string orders (order('comments.id DESC') and order('posts.rank DESC, comments.id DESC') load comment 5 instead of 7 on PostgreSQL, where main loads 7) and fallback_order(id: :desc) loads the wrong comment on SQLite; nested through stays wrong. Widening picks_one_record? to has_one? everywhere also makes nested-through links stop where lazy loading does not. Stopped as instructed, no second design; the coordinator opens the issue. Held."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61031","open PRs naming join_constraints, partition_join, own_limits? that change activerecord/lib/active_record/associations/join_dependency/join_association.rb"], hits: ["names join_constraints, changes its file (2 open PRs name it): rails/rails#60425 (PR, open, gmcgibbon): Bind has_many :through join-table scopes to the aliased join table","names join_constraints, changes its file (2 open PRs name it): rails/rails#55358 (PR, open, endenis): [Fix #55177] Put conditions into where clause instead of join constraints"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "b495e4bec67d490ca669db780a20c88a1472c0a4", date: 2026-12-29, verdict: changes, open: "partition hides the link table: sibling eager_load of the link and outer posts conditions raise; outer where(posts) breaks; fallback_order partitions; narrower alternative (correlated key match, independent of HOL1) offered as a prototype for delta review; body wording changes"}
  - {reviewer: astra, orb: TU-035P20RkIkNFoOguRtsyVg, head: "a0519fd6baf95e89e915679b0bb63b703edb8ca1", date: 2027-01-01, verdict: changes, open: "numbers_links? disagrees with the join once the table is aliased (distinct); duplicate alias on schema-qualified self-joins; raw SQL join in the scope collides with the link; scopes and deprecation warnings run twice; all reproduced, head dropped"}
  - {reviewer: neon, orb: TU-035P20UH8zUipqNkzylZLs, head: "a0519fd6baf95e89e915679b0bb63b703edb8ca1", date: 2027-01-01, verdict: changes, open: "same distinct and schema-qualified regressions found independently; limits warning logged before the distinct_on error; all reproduced, head dropped"}
---

# Closing comment for the issue (first paragraph posted 2027-01-01, 61155 closed, with Thomas's OK)

Fixed on main by #61210: `eager_load` now loads the newest comment and returns each author once.

A condition on `posts` beside it, such as `eager_load(:newest_comment).where.not(posts: { id: nil })`, now raises, as it already did for a scope with a `limit`.

## For Thomas

There is no PR: the query we reported works on main. What is left is a separate bug of the unreleased option on SQLite and MariaDB: eager loading a picking `:through` association together with the association it goes through.

```ruby
class Author < ActiveRecord::Base
  has_many :posts
  has_many :top_comments, -> { order(id: :desc).limit(2) }, through: :posts, source: :comments, limits_per_record: true
end

Author.eager_load(:posts, :top_comments) # applies the limit per post, not per author
Author.eager_load(:top_comments, :posts) # raises StatementInvalid
```

PostgreSQL and MySQL 8 are right, since `8441a80f8c` stopped sharing the joins of a `LATERAL` subquery. Without `LATERAL`, the subquery holds the join of `posts` too, but the rest of the query still shares it. Not sharing is easy. Then the link needs a name inside the subquery that no order, join or alias in the scope collides with, and that choice has to be made before the code that decides on the subquery runs. Both attempts got a case of that wrong. The maintainer changes this code almost daily and can restructure it, so it was reported as rails/rails 61375 ([text](../../../../docs/upstream-drafts/rails-limits-per-record-link-sibling.md)).
