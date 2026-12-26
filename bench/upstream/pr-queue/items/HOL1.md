---
id: HOL1
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record has_one in eager_load"
reviewer: astra
branch: thomasklemm/has-one-offset-limits-per-record
head: "abc82884b6583d6b1001a060086649f5f2e14c8f"
base: main
built_on: "144524e7052c56f2ddddc9906b27ce7593ac3d46"
introduced_by: 61031
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc, fixtures/corpus/rails-82-diff/patches/hol1-has-one-offset-limits-per-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-26-hol1-v2.tar.xz]
impact: "Unreleased, opt-in. Affects joins, left joins and eager loading of a `has_one` with an offset and no explicit limit when `limits_per_record` is enabled on the association or by default. Multiple matching rows can cause pagination to return the wrong owners. The example in #61053 uses this shape. No released Rails version includes the option."
rank: 30
risky: false
state: held
note: "2026-12-26 (8.2 association differential): built, held for Thomas. A bug in a feature merged in the last two days, by its author's own example. Branch is local to the building orb (not pushed, per the round's brief); the patch is in the record. Astra asked for a negative-offset correction on SQLite (row_number range matched nothing); adopted verbatim with its SQLite-only test; Astra approved abc82884b6 in a delta round. Offset test fails on main 144524e705 and passes with the change on SQLite, PostgreSQL 17 and MariaDB 11.8; the negative-offset test fails without its line. Association, relation and finder tests pass on SQLite and PostgreSQL and on MariaDB apart from 6–7 find_or_create_by concurrency failures that vary between runs and also occur on base. Differential probe: harness with limits_per_record_by_default changes SQL only in the 18 second_post cases per adapter (plus IN-list order on MariaDB). Still wrong on base and head, separate from this patch: explicit limit(2).offset(1) with dense owners, limit(0).offset(1) vs lazy loading, offsets on both through links (NoMethodError), and on MariaDB offset(-1) raising lazily but loading under eager_load. No CHANGELOG entry: the feature is unreleased."
ownership: {date: 2026-12-26, checked: ["open PRs cross-referencing #61031","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/has-one-offset-l)","open PRs naming configurations, limits_per_record? that change activerecord/CHANGELOG.md, activerecord/lib/active_record/associations.rb, activerecord/lib/active_record/core.rb, activerecord/lib/active_record/reflection.rb, guides/source/association_basics.md, guides/source/configuring.md"], hits: ["names configurations, changes its file (27 open PRs name it): rails/rails#50761 (PR, open, p8): Improve documentation of ActiveRecord::Core.configurations","names configurations, changes its file (27 open PRs name it): rails/rails#58515 (PR, open, skatkov): docs: add RDoc singleton-method directives for ActiveRecord::Core","names configurations, changes its file (27 open PRs name it): rails/rails#59029 (PR, open, nertzy): Add `clobber:` option to `ActiveRecord::Base.establish_connection`","names configurations, changes its file (27 open PRs name it): rails/rails#43510 (PR, open, eileencodes): Add ability to define connections in a yaml file","names configurations, changes its file (27 open PRs name it): rails/rails#43361 (PR, open, seanpdoyle): Configure Controller, Integration, Mailer, and View test HTML assertions"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "e20e8e056cdbdb36a1cd5d6a4a96f24a9e4ef164", date: 2026-12-26, verdict: changes, open: "negative offset returns nil under eager_load on SQLite; PR body lists databases; record overstates parity and counts"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "abc82884b6583d6b1001a060086649f5f2e14c8f", date: 2026-12-26, verdict: approve, open: "none; delta round on the adopted correction, both files byte-for-byte the tested candidate; v2 archive and six probe outputs reproduced, scope tests 57/118/56 green"}
---

# Read one row for each owner of a `has_one` with an offset per record

With `limits_per_record`, a `has_one` whose scope has an `offset` but no `limit` joins every row past the offset. The owners' `LIMIT` then counts joined rows instead of owners.

```ruby
class Author < ActiveRecord::Base
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post",
    limits_per_record: true
end

# Five authors with three posts each, numbered 10–12, 20–22, and so on.
Author.order(:id).limit(2).offset(1).eager_load(:second_post).map { [it.id, it.second_post&.id] }
# => [[1, 12], [2, 21]]
# Expected: [[2, 21], [3, 31]]
```

The join already picks one row for an ordered `has_one` without an offset. Apply the same limit after an offset, leaving an explicit limit alone. This affects only associations using the unreleased `limits_per_record` option.
