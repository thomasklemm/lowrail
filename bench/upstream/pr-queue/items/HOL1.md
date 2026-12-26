---
id: HOL1
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record has_one in eager_load"
reviewer: astra
branch: thomasklemm/has-one-offset-limits-per-record
head: "e20e8e056cdbdb36a1cd5d6a4a96f24a9e4ef164"
base: main
built_on: "144524e7052c56f2ddddc9906b27ce7593ac3d46"
introduced_by: 61031
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc, fixtures/corpus/rails-82-diff/patches/hol1-has-one-offset-limits-per-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz]
impact: "Unreleased, opt-in: only apps that turn on limits_per_record (per association, since #61053, or limits_per_record_by_default, since #61031, both merged 2026-12-25/26) and eager_load a has_one whose scope has an offset and no limit. There it returns the wrong owners when the owners are paginated and an arbitrary record per owner otherwise; preload and loading one by one are right. No released Rails has the option, so no app has the shape yet. The example in #61053's own message (runner_up_post, order + offset) is this shape."
rank: 30
risky: false
state: held
note: "2026-12-26 (8.2 association differential): built, held for Thomas. A bug in a feature merged in the last two days, by its author's own example; the fix is one condition. Branch is local to the building orb (not pushed, per the round's brief); the patch is in the record. New test fails on main 144524e705 and passes with the change on SQLite, PostgreSQL 17 and MariaDB 11.8; association, relation and finder tests pass on all three (MariaDB's create_or_find_by concurrency failures also on base). Differential probe: harness with limits_per_record_by_default, base vs head, changes only the has_one-with-offset cases (and a has_one :through with an offset, which had the same bug). No CHANGELOG entry: the feature is unreleased."
ownership: {date: 2026-12-26, checked: ["open PRs cross-referencing #61031","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/has-one-offset-l)","open PRs naming configurations, limits_per_record? that change activerecord/CHANGELOG.md, activerecord/lib/active_record/associations.rb, activerecord/lib/active_record/core.rb, activerecord/lib/active_record/reflection.rb, guides/source/association_basics.md, guides/source/configuring.md"], hits: ["names configurations, changes its file (27 open PRs name it): rails/rails#50761 (PR, open, p8): Improve documentation of ActiveRecord::Core.configurations","names configurations, changes its file (27 open PRs name it): rails/rails#58515 (PR, open, skatkov): docs: add RDoc singleton-method directives for ActiveRecord::Core","names configurations, changes its file (27 open PRs name it): rails/rails#59029 (PR, open, nertzy): Add `clobber:` option to `ActiveRecord::Base.establish_connection`","names configurations, changes its file (27 open PRs name it): rails/rails#43510 (PR, open, eileencodes): Add ability to define connections in a yaml file","names configurations, changes its file (27 open PRs name it): rails/rails#43361 (PR, open, seanpdoyle): Configure Controller, Integration, Mailer, and View test HTML assertions"]}
passes: []
---

# Read one row for each owner of a `has_one` with an offset per record

`limits_per_record` joins a `has_one` whose scope has an `offset` and no `limit` by a `LATERAL` subquery, or a window function, that keeps every record past the offset. `eager_load` then gets several rows for an owner:

```ruby
class Author < ActiveRecord::Base
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post",
    limits_per_record: true
end

# Five authors with three posts each, author 1's are 10, 11 and 12.
Author.order(:id).limit(2).offset(1).eager_load(:second_post).map { [it.id, it.second_post&.id] }
# => [[1, 12], [2, 21]]
# Loading each author's association on its own gives [[2, 21], [3, 31]].
```

The owners' `LIMIT` counts those rows rather than owners, so it returns the wrong authors, and each author gets whichever of its rows the join reads first. `preload` is not affected.

A `has_one` whose scope only orders already gets a `LIMIT` of one in the subquery. This adds it whenever the scope has no `limit` of its own, which covers an `offset`. The new test fails without the change on SQLite, PostgreSQL and MariaDB.
