---
id: SLD1
repo: rails/rails
kind: fix
area: "Active Record, schema loading"
reviewer: "matthewd (59530), adrianna-chang-shopify"
branch: failed-schema-load-deadlock
head: "e0cc2ada8fa820d1dff8bc9a6e3e37ad0c4d7d99"
base: main
built_on: "c975c8e124c9098c5309148b8e24408ac404052a"
introduced_by: 59530
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-9691-7066-9822-3e337921311c
evidence: [bench/upstream/sld1]
impact: "Unreleased 8.2 regression since 2026-11-09: if the schema load of an STI parent fails while another thread loads a subclass, both block for good, and so does every later request that needs one of these schemas, also after the database works again. Connections refused for up to 40 ms or a full pool during the first requests are enough, on PostgreSQL with ordinary threads; 8.1.4.1 is not affected."
rank: 1
risky: true
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "e0cc2ada8fa820d1dff8bc9a6e3e37ad0c4d7d99", base: "93b40e3e7ae27a7bd354f8e3b2ee091256d73dd9", ran: ["coordinator, merged into base, sqlite3: schema_loading_test.rb 18 runs, no failures; the deadlock test fails without the lib change; with SHR1 merged too, 23 runs, and inheritance_test.rb 80 runs, no failures", "coordinator, PostgreSQL 15 on base: outage.rb refused and failed_load.rb enum block at the 1st model without the change, and finish 100 and 200 models with it", "The runs below are from the head on c975c8e124", "bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11911 runs, no failures, 61 skips", "bundle exec rake test:sqlite3:ractor: 11257 runs, no failures, 33 skips", "bundle exec rake test:mysql2 (MariaDB 11.8.10, innodb_snapshot_isolation=OFF): 12086 runs, no failures, 73 skips", "bundle exec rake test:postgresql (17): 13060 runs, no failures, 32 skips", "ARCONN=trilogy and sqlite3_mem, schema_loading_test.rb: 18 runs, no failures", "script/min-versions with schema_loading_test.rb and inheritance_test.rb: SQLite 3.37.2 and 3.46.1, PostgreSQL 10.21, MySQL 5.7.9, Ruby 3.3.5, no failures", "bundle exec rubocop on the changed files"], skipped: ["the full trilogy suite", "the full suite on the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2027-01-02: found by Opus while reviewing SHR1, independent of it: SHR1 alone blocks like main, and the two merge cleanly. Suggested to open before SHR1, because an outage is enough. Risk to review: threads, lock order, fibers. Two heads were dropped: one monitor per hierarchy (new deadlocks, checkout timeouts) and a list per thread (lost resets between fibers). Known difference: a hook that rescues another model's failed load sees its subclass's old columns until the hook's load ends. Open rails/rails 59643 conflicts in two adjacent lines; keep both. Not fixed here: a load_schema! hook that calls attribute can still block, older than 59530 (evidence README). Neon was not asked: Gemini was unavailable for ECL1 the same day."
ownership: {date: 2027-01-02, checked: ["open PRs cross-referencing #59530","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:failed-schema-load-deadlock:)","open PRs naming id, primary_key_values_present?, id=, id?, id_before_type_cast, id_was, id_in_database, id_for_database, primary_key_is_composite?, primary_key that change activerecord/lib/active_record/attribute_methods/composite_primary_key.rb, activerecord/lib/active_record/attribute_methods/primary_key.rb, activerecord/lib/active_record/attribute_methods/write.rb, activerecord/lib/active_record/attributes.rb, activerecord/lib/active_record/connection_adapters/abstract/schema_definitions.rb, activerecord/lib/active_record/connection_adapters/ractor_connection_handler/mysql_proxy_adapter.rb, activerecord/lib/active_record/core.rb, activerecord/lib/active_record/inheritance.rb, activerecord/lib/active_record/model_schema.rb, activerecord/lib/active_record/model_schema/schema_context.rb, activerecord/lib/active_record/model_schema/schema_context/attributes.rb, activerecord/lib/active_record/model_schema/schema_context/mapped_table.rb, activerecord/lib/active_record/persistence.rb, activerecord/lib/active_record/relation/query_methods.rb, activerecord/lib/active_record/timestamp.rb, activesupport/lib/active_support/ractors.rb, activesupport/lib/active_support/ractors/cell.rb, activesupport/lib/active_support/testing/ractors_assertions.rb"], hits: ["names id, changes its file (270 open PRs name it): rails/rails#53194 (PR, open, cmaruz): `ActiveRecord::Persistence#reload` set id on RecordNotFound exception","names id, changes its file (270 open PRs name it): rails/rails#60786 (PR, open, irvanmhndra): Document duplicate column names in select [ci skip]","names id, changes its file (270 open PRs name it): rails/rails#61345 (PR, open, kamipo): Sort `disable_joins` associations in SQL","names id, changes its file (270 open PRs name it): rails/rails#60171 (PR, open, bk-az): Add `_as` to give association joins a table alias","names id, changes its file (270 open PRs name it): rails/rails#59948 (PR, open, seanpdoyle): Detect N+1 queries in collections with `:n_plus_one_only` mode","names id, changes its file (270 open PRs name it): rails/rails#61038 (PR, open, muratrahmikurtul): Fix uniqueness validation with siblings marked for destruction","names id, changes its file (270 open PRs name it): rails/rails#60788 (PR, open, vishwakt): Document that in_order_of can't be combined with distinct on PostgreSQL","names id, changes its file (270 open PRs name it): rails/rails#45724 (PR, open, jonathanhefner): Support distributed preloading calls","names id, changes its file (270 open PRs name it): rails/rails#45413 (PR, open, gwincr11): Dynamic Includes","names id, changes its file (270 open PRs name it): rails/rails#56654 (PR, open, ItaloCobains): Add support for scoped preloading with select in associations","names id, changes its file (270 open PRs name it): rails/rails#45231 (PR, open, doliveirakn): Allows associations to be automatically preloadable.","names id, changes its file (270 open PRs name it): rails/rails#45305 (PR, open, fatkodima): Add foreign key in the same statement as adding a column for PostgreSQL","names id, changes its file (270 open PRs name it): rails/rails#56614 (PR, open, dan1d): Raise UnknownPrimaryKey for writes without primary key","names id, changes its file (270 open PRs name it): rails/rails#46214 (PR, open, r7kamura): Add `ActiveRecord::Persistence#exists?`","names primary_key, changes its file (23 open PRs name it): rails/rails#53454 (PR, open, andriy-baran): Allow user to specify which columns should be loaded for preloaded associations"]}
passes:
  - {reviewer: thomas, head: "e0cc2ada8fa820d1dff8bc9a6e3e37ad0c4d7d99", date: 2027-01-02, verdict: approve, open: "standing approval for reviewed Rails bug fixes (DECISIONS). He has not read this diff"}
  - {reviewer: astra, orb: "TU-035P8JFNZzhOjExEvJ5Iqy", head: "29fc000ab923552ec00ba91aac0afffbf7d9af09", date: 2027-01-02, verdict: changes, open: "the shared monitor adds deadlocks and a checkout timeout; reproduced, replaced"}
  - {reviewer: astra, orb: "TU-035PATRLhJIOufaItU4I5a", head: "22be94b2d9cd3ccdaab0d31023091b3b57251783", date: 2027-01-02, verdict: changes, open: "interleaved fibers lose the reset; reproduced, fixed. OpenAI's safety check stopped a first review of this head"}
  - {reviewer: opus, orb: "TU-035P8JGpMH4GXOJnZZM8q9", head: "22be94b2d9cd3ccdaab0d31023091b3b57251783", date: 2027-01-02, verdict: changes, open: "a non-public override raised NoMethodError; reproduced, fixed"}
  - {reviewer: astra, orb: "TU-035PATRLhJIOufaItU4I5a", head: "e0cc2ada8fa820d1dff8bc9a6e3e37ad0c4d7d99", date: 2027-01-02, verdict: approve, open: "one phrase of the body, applied"}
  - {reviewer: opus, orb: "TU-035P8JGpMH4GXOJnZZM8q9", head: "e0cc2ada8fa820d1dff8bc9a6e3e37ad0c4d7d99", date: 2027-01-02, verdict: approve, open: "corrections to the evidence README only, applied; send in the deferred reset has no test"}
---

# Fix deadlock between a failed schema load and a subclass load

On main, a short database outage during the first requests can block a model with STI subclasses until the process restarts:

```ruby
class User < ApplicationRecord; end
class Admin < User; end

Thread.new { User.new }  # the connection is refused
Thread.new { Admin.new } # connects
```

When `User`'s schema load fails, it resets its subclasses while it still holds its own monitor, so it waits for `Admin`'s. Since #59530, `Admin` can hold its monitor while it waits for `User` to load the primary key. Neither continues, and everything that later needs one of these schemas waits for them, even after the database works again. A checkout timeout or an enum without its column can cause it too. 8.1 isn't affected.

This resets only the failed model under its monitor, and its subclasses after the outermost schema load has released its monitors. Resetting them right after the parent's monitor is released could still deadlock two subclasses whose parent fails to load for both.

## For Thomas

What breaks: the first time Rails uses a kind of record, it asks the database which columns it has. If the database can't be reached at that moment, this fails, and Rails should simply try again with the next request. But if another request asks for a more specific kind at the same time (an admin is a kind of user), the two wait for each other forever. From then on, every request that needs users hangs, although the database is back. Only a restart helps.

What changes: the failed request first lets go of what it holds, and only then tells the more specific kinds to start over.

Why it is safe: the same things are reset as before, only a moment later. When nothing fails, nothing changes.
