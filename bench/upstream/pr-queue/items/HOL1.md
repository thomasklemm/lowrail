---
id: HOL1
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record has_one :through in eager_load"
reviewer: astra
branch: thomasklemm/has-one-through-offset-limits-per-record
head: "987d2e243490d3d9d9bdf430068600ea29467a42"
base: main
built_on: "e74ea732ce703f13c54667a8408c4674448e9d12"
introduced_by: 61031
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc, fixtures/corpus/rails-82-diff/patches/hol1-has-one-through-offset-limits-per-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-26-hol1-v2.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-27-hol1-v3.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-29-hol1-v4.tar.xz]
impact: "Unreleased, opt-in. Affects joins, left joins and eager loading of a `has_one :through` with an offset and no explicit limit when `limits_per_record` is enabled on the association or by default: an owner gets a row for every record past the offset, so pagination returns the wrong owners. The plain `has_one` form was fixed upstream on 2026-12-27. No released Rails version includes the option."
rank: 30
risky: false
state: merged
pr: 61153
note: "2026-12-29 (Astra, new orb, T-01a2c1e4-cc70-74e8-ba65-b51c03fd1a92): 987d2e2434 verified on main e74ea732ce, which already has the maintainer's three commits of that day. Test red on main and green on head, scope tests 92/162/159 on SQLite 3.55.0, PostgreSQL 17.12 and MySQL 8.0.46; no full suite, no MariaDB rerun. 61138 alone does not fix it and combines cleanly (94/164/161). An explicit limit in the scope is replaced by one, also without an offset: with limit(0), joins goes from no owner to owners 1 and 2, and where.missing from all three to owner 3; eager_load now matches lazy loading, preload still returns nil. The body now says so. Already different on main: a source ordered DESC under a through ordered ASC with offset(1) gives another record under eager_load and preload than lazily; distinct.order(:id).offset(1) raises lazily on PostgreSQL and MySQL. 2026-12-29 (Thomas left it to the coordinator): body now starts with a link to the merged plain has_one fix, 61095; nobody tagged. 2026-12-26 (8.2 association differential): built for the plain has_one with an offset (abc82884b6, Astra approved), held. 2026-12-27: upstream fixed that form (e2a7f9cd91, merged in 2fbb0348f2; cut to reads_one_record? by 135dab175e), so abc82884b6 is superseded, never pushed. Thomas narrowed HOL1 to the has_one :through form main leaves out, rebuilt as one line (reads_one_record? -> has_one? at the join subquery limit!(1)) and one test on main 90a920b270. Negative offsets are left alone on purpose (Thomas; Astra's blocker on 3a16abce42, declined): with offset(-1) on a has_one :through, eager_load returns associated records on base and nil for every owner on head on both SQLite and MariaDB, as main's plain has_one already does. Preload still returns records on both. Lazy loading returns records on SQLite and raises on MariaDB. PostgreSQL raises for all three strategies on both trees. Test fails without the change on SQLite, PostgreSQL 17 and MariaDB 11.8; suites match base (MariaDB find_or_create_by concurrency failures on both). Through probe: fixes eager_load in all 7 offset-on-the-through combinations per adapter, nothing newly wrong. Separate, not in this patch: an ordered has_one :through without an offset is never partitioned and is wrong under eager_load (the fix is in applied_limits/picks_one_record?, larger, and a 3-line try broke a link offset); offsets on the through link or both links; some preload through shapes. 2026-12-29: main changed this code on 2026-12-28 (reader = the source where it picks for each record in between; the explicit-limit guard dropped), so the coordinator rebuilt the commit on e74ea732ce as 987d2e2434 (reader.reads_one_record? -> reader.has_one?, same test and message) and pushed it after Thomas synced the fork. Verified on SQLite, PostgreSQL and MariaDB: test red on base and green on head, scope tests 92/162/95, suites match base. Through probe (26 shapes) fixes eager_load with the offset on the through association, limit(2) and limit(2).offset(1) included, nothing newly wrong but SQLite offset(-1). An offset on a has_many source (t_source_off) stays wrong on base and head; reader.has_one? || self.reflection.has_one? would fix it, left out (Astra: broader, separate). With limit(0) plus an offset, eager_load now matches lazy loading on head while preload still returns nil. chaadow's open PR 61138 (source_type links) doesn't cover it and merges cleanly. Draft PR thomasklemm/rails 5 opened against the fork's main for Thomas; he saw it and approved opening it upstream on 2026-12-29. No CHANGELOG entry: the feature is unreleased."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61031","open PRs naming join_constraints that change activerecord/lib/active_record/associations/join_dependency/join_association.rb"], hits: ["names join_constraints, changes its file (2 open PRs name it): rails/rails#60425 (PR, open, gmcgibbon): Bind has_many :through join-table scopes to the aliased join table","names join_constraints, changes its file (2 open PRs name it): rails/rails#55358 (PR, open, endenis): [Fix #55177] Put conditions into where clause instead of join constraints"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "e20e8e056cdbdb36a1cd5d6a4a96f24a9e4ef164", date: 2026-12-26, verdict: changes, open: "negative offset returns nil under eager_load on SQLite; PR body lists databases; record overstates parity and counts"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "abc82884b6583d6b1001a060086649f5f2e14c8f", date: 2026-12-26, verdict: approve, open: "none; delta round on the adopted correction, both files byte-for-byte the tested candidate; v2 archive and six probe outputs reproduced, scope tests 57/118/56 green"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "3a16abce422178db2b08ab986f349578d4e75f94", date: 2026-12-27, verdict: changes, open: "SQLite offset(-1) through: eager_load nil on head, record on base (declined: Thomas dropped negative-offset handling); has_one? fits reads_one_record? comment incl. :source; order-only case separate; first_post limits_per_record in the example (adopted); joins_check oracle (adopted)"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "b4cb008fbcf594af619e4006a4ba09d1509371e7", date: 2026-12-27, verdict: approve, open: "none with the negative-offset decision taken as given; message-only delta verified, fork-safe text, corrected joins/left_joins oracle passes every page on all three adapters"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "987d2e243490d3d9d9bdf430068600ea29467a42", date: 2026-12-29, verdict: approve, open: "none with the negative-offset boundary; verified pushed head, 26-shape probe, scope tests 92/162/95, suite logs with the same six MariaDB failures; :source predicates agree; limit(2)/limit(2).offset(1) match lazy; t_source_off out of scope (OR variant broader, separate); record the limit(0) preload difference"}
  - {reviewer: astra, orb: T-01a2c1e4-cc70-74e8-ba65-b51c03fd1a92, head: "987d2e243490d3d9d9bdf430068600ea29467a42", date: 2026-12-29, verdict: approve, open: "mention explicit limits in the body (done)"}
  - {reviewer: thomas, head: "987d2e243490d3d9d9bdf430068600ea29467a42", date: 2026-12-29, verdict: approve, open: "saw the fork draft; asked to open it as a PR"}
---

# Read one row for each owner of a `has_one :through` with an offset per record

Follow-up to #61095, which fixed this for a plain `has_one`.

With `limits_per_record`, a `has_one :through` whose scope has an `offset` and no `limit` joins every record past the offset, so eager loading gets several rows for an owner:

```ruby
class Author < ActiveRecord::Base
  has_one :first_post, -> { order(:id) }, class_name: "Post", limits_per_record: true
  has_one :second_comment, -> { order(:id).offset(1) }, through: :first_post,
    source: :comments, limits_per_record: true
end

# Author 1's first post has three comments.
Author.order(:id).eager_load(:second_comment).pluck(:id) # => [1, 1, 2, 3]
```

The owners' `LIMIT` then counts those rows instead of owners, and an owner can get the wrong record.

The subquery adds a `LIMIT` of one only where the association reads one record by a key of its own, which leaves `has_one :through` out. A `has_one` reads one record either way. A `limit` in the scope itself is replaced by one too, as lazy loading does. This affects only associations using the unreleased `limits_per_record` option.
