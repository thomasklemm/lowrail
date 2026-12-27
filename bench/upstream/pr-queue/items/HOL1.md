---
id: HOL1
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record has_one :through in eager_load"
reviewer: astra
branch: thomasklemm/has-one-through-offset-limits-per-record
head: "b4cb008fbcf594af619e4006a4ba09d1509371e7"
base: main
built_on: "90a920b270b764709ed33ce0cb2c39ff9555c556"
introduced_by: 61031
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc, fixtures/corpus/rails-82-diff/patches/hol1-has-one-through-offset-limits-per-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-26.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-26-hol1-v2.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-27-hol1-v3.tar.xz]
impact: "Unreleased, opt-in. Affects joins, left joins and eager loading of a `has_one :through` with an offset and no explicit limit when `limits_per_record` is enabled on the association or by default: an owner gets a row for every record past the offset, so pagination returns the wrong owners. The plain `has_one` form was fixed upstream on 2026-12-27. No released Rails version includes the option."
rank: 30
risky: false
state: held
note: "2026-12-26 (8.2 association differential): built for the plain has_one with an offset (abc82884b6, Astra approved), held. 2026-12-27: upstream fixed that form (e2a7f9cd91, merged in 2fbb0348f2; cut to reads_one_record? by 135dab175e), so abc82884b6 is superseded, never pushed. Thomas narrowed HOL1 to the has_one :through form main leaves out, rebuilt as one line (reads_one_record? -> has_one? at the join subquery limit!(1)) and one test on main 90a920b270. Negative offsets are left alone on purpose (Thomas; Astra's blocker on 3a16abce42, declined): with offset(-1) on a has_one :through, eager_load returns associated records on base and nil for every owner on head on both SQLite and MariaDB, as main's plain has_one already does. Preload still returns records on both. Lazy loading returns records on SQLite and raises on MariaDB. PostgreSQL raises for all three strategies on both trees. Test fails without the change on SQLite, PostgreSQL 17 and MariaDB 11.8; suites match base (MariaDB find_or_create_by concurrency failures on both). Through probe: fixes eager_load in all 7 offset-on-the-through combinations per adapter, nothing newly wrong. Separate, not in this patch: an ordered has_one :through without an offset is never partitioned and is wrong under eager_load (the fix is in applied_limits/picks_one_record?, larger, and a 3-line try broke a link offset); offsets on the through link or both links; some preload through shapes. Draft PR in thomasklemm/rails for Thomas not opened yet: pushing the base and fix branches was refused because the connected token has only public_repo scope and the branches bring in upstream workflow changes the fork lacks (needs the workflow scope, or the fork's main synced first). Stays held until he has seen the draft. No CHANGELOG entry: the feature is unreleased."
ownership: {date: 2026-12-27, checked: ["open PRs cross-referencing #61031","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:thomasklemm/has-one-through-)","open PRs naming configurations, limits_per_record? that change activerecord/CHANGELOG.md, activerecord/lib/active_record/associations.rb, activerecord/lib/active_record/core.rb, activerecord/lib/active_record/reflection.rb, guides/source/association_basics.md, guides/source/configuring.md"], hits: ["names configurations, changes its file (27 open PRs name it): rails/rails#50761 (PR, open, p8): Improve documentation of ActiveRecord::Core.configurations","names configurations, changes its file (27 open PRs name it): rails/rails#58515 (PR, open, skatkov): docs: add RDoc singleton-method directives for ActiveRecord::Core","names configurations, changes its file (27 open PRs name it): rails/rails#59029 (PR, open, nertzy): Add `clobber:` option to `ActiveRecord::Base.establish_connection`","names configurations, changes its file (27 open PRs name it): rails/rails#43510 (PR, open, eileencodes): Add ability to define connections in a yaml file","names configurations, changes its file (27 open PRs name it): rails/rails#43361 (PR, open, seanpdoyle): Configure Controller, Integration, Mailer, and View test HTML assertions","names limits_per_record?, changes its file (1 open PRs name it): rails/rails#61103 (PR, open, kamipo): Match a picked record by its whole composite key"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "e20e8e056cdbdb36a1cd5d6a4a96f24a9e4ef164", date: 2026-12-26, verdict: changes, open: "negative offset returns nil under eager_load on SQLite; PR body lists databases; record overstates parity and counts"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "abc82884b6583d6b1001a060086649f5f2e14c8f", date: 2026-12-26, verdict: approve, open: "none; delta round on the adopted correction, both files byte-for-byte the tested candidate; v2 archive and six probe outputs reproduced, scope tests 57/118/56 green"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "3a16abce422178db2b08ab986f349578d4e75f94", date: 2026-12-27, verdict: changes, open: "SQLite offset(-1) through: eager_load nil on head, record on base (declined: Thomas dropped negative-offset handling); has_one? fits reads_one_record? comment incl. :source; order-only case separate; first_post limits_per_record in the example (adopted); joins_check oracle (adopted)"}
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "b4cb008fbcf594af619e4006a4ba09d1509371e7", date: 2026-12-27, verdict: approve, open: "none with the negative-offset decision taken as given; message-only delta verified, fork-safe text, corrected joins/left_joins oracle passes every page on all three adapters"}
---

# Read one row for each owner of a `has_one :through` with an offset per record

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

The subquery adds a `LIMIT` of one only where the association reads one record by a key of its own, which leaves `has_one :through` out. A `has_one` reads one record either way. This affects only associations using the unreleased `limits_per_record` option.
