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
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_offset_probe.rb, fixtures/corpus/rails-82-diff/patches/hol2-has-one-through-order-limits-per-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-29-hol2.tar.xz]
impact: "Unreleased, opt-in. Eager loading, joins and left joins of a `has_one :through` whose scope only orders, with `limits_per_record` on: the join is never split per owner, so an owner keeps an arbitrary record of the chain and paginated owners come back wrong. No released Rails version includes the option."
rank: 31
risky: false
state: held
note: "2026-12-29: found by the 8.2 association differential under HOL1. Still wrong on main e74ea732ce; no open PR covers it (chaadow's 61138 changes source_type links only). Head b495e4bec6 (stacked on HOL1 61153) splits the ordered has_one :through per owner via own_limits?/partition_join. It fixes the probe shapes but Astra found, and I reproduced on SQLite, PostgreSQL and MariaDB, that it hides the link table (posts) inside the subquery: eager_load(:newest_comment, :first_post) and eager_load(:newest_comment).where.not(posts: {id: nil}) raise StatementInvalid where main runs, an outer where on posts fails, and fallback_order(id: :desc) now partitions. Do not open b495e4bec6. Astra's alternative on 987d2e2434 (correlated LIMIT 1 key match for an ordered has_one through one link to a collection; independent of HOL1) passes scope tests 93/163/96, its test fails without it, and in the probes it fixes ordered, ranked, distinct, select, explicit-join, SQL-order and link-offset shapes with sibling eager loads working and nothing newly wrong; nested through and PostgreSQL distinct stay wrong. It is a new code path behind a seven-part guard written by the reviewer, so it waits for Thomas or the coordinator to choose before adopting and re-reviewing. Held."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61031","open PRs naming join_constraints, partition_join, own_limits? that change activerecord/lib/active_record/associations/join_dependency/join_association.rb"], hits: ["names join_constraints, changes its file (2 open PRs name it): rails/rails#60425 (PR, open, gmcgibbon): Bind has_many :through join-table scopes to the aliased join table","names join_constraints, changes its file (2 open PRs name it): rails/rails#55358 (PR, open, endenis): [Fix #55177] Put conditions into where clause instead of join constraints"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "b495e4bec67d490ca669db780a20c88a1472c0a4", date: 2026-12-29, verdict: changes, open: "partition hides the link table: sibling eager_load of the link and outer posts conditions raise; outer where(posts) breaks; fallback_order partitions; narrower alternative (correlated key match, independent of HOL1) offered as a prototype for delta review; body wording changes"}
---

# Keep the record an ordered `has_one :through` picks per record

Follow-up to #61153, which this builds on. #61109 did the same for an ordered `has_one` link of a chain.

With `limits_per_record`, a `has_one :through` whose scope only orders is joined like any other through association, so eager loading reads every record of the chain and an owner keeps whichever row comes first:

```ruby
class Author < ActiveRecord::Base
  has_one :first_post, -> { order(:id) }, class_name: "Post", limits_per_record: true
  has_one :newest_comment, -> { order(id: :desc) }, through: :first_post,
    source: :comments, limits_per_record: true
end

# Author 1's first post has two comments.
Author.order(:id).eager_load(:newest_comment).pluck(:id) # => [1, 1, 2, 3]
```

A `has_one` already reads the record its order picks when it is not through. This counts the order of a `has_one :through` as a limit of its own too, unless a link of its chain picks its records first. This affects only associations using the unreleased `limits_per_record` option.
