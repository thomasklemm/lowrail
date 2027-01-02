---
id: SHR1
repo: rails/rails
kind: fix
area: "Active Record, schema loading"
reviewer: "matthewd (59530), adrianna-chang-shopify"
branch: schema-hooks-after-concurrent-reset
head: "c91453b47f4adafa39865c3ac5caeec1b245433c"
base: main
built_on: "003a7d3349534186021b5824c2fa4ccef953ab76"
introduced_by: 59530
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-9691-7066-9822-3e337921311c
evidence: [bench/upstream/shr1]
impact: "Unreleased 8.2 regression since 2026-11-09: when one thread resets a model while another loads its schema, the model can keep state from the old columns until the next reset. After a type column is added, User.new(type: \"Admin\") can return a User, and saving it skips Admin's validations and callbacks. After a column is dropped, every User.new can raise an ArgumentError. Skipped load_schema! hooks can leave encrypted attributes without the validation for a shortened column. We reproduced the wrong class with ordinary threads and a reset before and after the change; with one reset only by forcing it to overlap the first load. In the same two-reset scenario 8.1.4.1 usually kept all the old columns, so User.new(type: \"Admin\") raised UnknownAttributeError instead."
rank: 7
risky: true
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "c91453b47f4adafa39865c3ac5caeec1b245433c", base: "6a14d2b4bb1a9554f0b522cd749b08af6ad7e14b", ran: ["coordinator, merged into base, sqlite3: schema_loading_test.rb 20 runs, no failures; 4 failures without the lib change", "The runs below are from the head on 003a7d3349", "bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11901 runs, no failures, 61 skips", "ARCONN=ADAPTER bundle exec ruby -Itest test/cases/schema_loading_test.rb in activerecord for sqlite3, postgresql (17), mysql2 and trilogy (MariaDB 11.8.10): 20 runs, no failures; sqlite3_ractor: 17 runs, no failures", "script/min-versions with schema_loading_test.rb and inheritance_test.rb: SQLite 3.37.2 and 3.46.1, PostgreSQL 10.21, MySQL 5.7.9, Ruby 3.3.5, no failures", "bundle exec rubocop on the changed files"], skipped: ["the full postgresql, mysql2, trilogy and sqlite3_ractor suites", "the full suite on the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2027-01-02: found while testing ECL1, independent of it. The first form (4525fc04de) moved only the hooks flag. Opus found the wrong class and the stale attribute_names in its reviews and wrote much of the code. An earlier head held the monitor in attribute_names and could deadlock; Astra and a second Opus found that, and the cell is Astra's. Both then found that copied classes shared it. Not taken: Astra's guard for attribute_names in an inherited hook before super, which already raises on main for ordinary models. Risk to review: threads, lock order, and hooks that reset their own model. Open rails/rails 59643 changes load_schema_context in the same file for forks and doesn't fix this. Approved by Astra and by the second Opus, who wrote only the line for copied classes and its test; queued by the coordinator, ranked in the middle because the trigger is narrow and not seen in an app. Neon was not asked: Gemini was unavailable for ECL1 the same day."
ownership: {date: 2027-01-02, checked: ["open PRs cross-referencing #59530","no branch diff (gh api repos/rails/rails/compare/main...thomasklemm:schema-hooks-after-concurren)","open PRs naming id, primary_key_values_present?, id=, id?, id_before_type_cast, id_was, id_in_database, id_for_database, primary_key_is_composite?, primary_key that change activerecord/lib/active_record/attribute_methods/composite_primary_key.rb, activerecord/lib/active_record/attribute_methods/primary_key.rb, activerecord/lib/active_record/attribute_methods/write.rb, activerecord/lib/active_record/attributes.rb, activerecord/lib/active_record/connection_adapters/abstract/schema_definitions.rb, activerecord/lib/active_record/connection_adapters/ractor_connection_handler/mysql_proxy_adapter.rb, activerecord/lib/active_record/core.rb, activerecord/lib/active_record/inheritance.rb, activerecord/lib/active_record/model_schema.rb, activerecord/lib/active_record/model_schema/schema_context.rb, activerecord/lib/active_record/model_schema/schema_context/attributes.rb, activerecord/lib/active_record/model_schema/schema_context/mapped_table.rb, activerecord/lib/active_record/persistence.rb, activerecord/lib/active_record/relation/query_methods.rb, activerecord/lib/active_record/timestamp.rb, activesupport/lib/active_support/ractors.rb, activesupport/lib/active_support/ractors/cell.rb, activesupport/lib/active_support/testing/ractors_assertions.rb"], hits: ["names id, changes its file (266 open PRs name it): rails/rails#53194 (PR, open, cmaruz): `ActiveRecord::Persistence#reload` set id on RecordNotFound exception","names id, changes its file (266 open PRs name it): rails/rails#60786 (PR, open, irvanmhndra): Document duplicate column names in select [ci skip]","names id, changes its file (266 open PRs name it): rails/rails#61345 (PR, open, kamipo): Sort `disable_joins` associations in SQL","names id, changes its file (266 open PRs name it): rails/rails#60171 (PR, open, bk-az): Add `_as` to give association joins a table alias","names id, changes its file (266 open PRs name it): rails/rails#59948 (PR, open, seanpdoyle): Detect N+1 queries in collections with `:n_plus_one_only` mode","names id, changes its file (266 open PRs name it): rails/rails#61038 (PR, open, muratrahmikurtul): Fix uniqueness validation with siblings marked for destruction","names id, changes its file (266 open PRs name it): rails/rails#60788 (PR, open, vishwakt): Document that in_order_of can't be combined with distinct on PostgreSQL","names id, changes its file (266 open PRs name it): rails/rails#45724 (PR, open, jonathanhefner): Support distributed preloading calls","names id, changes its file (266 open PRs name it): rails/rails#45413 (PR, open, gwincr11): Dynamic Includes","names id, changes its file (266 open PRs name it): rails/rails#56654 (PR, open, ItaloCobains): Add support for scoped preloading with select in associations","names id, changes its file (266 open PRs name it): rails/rails#45231 (PR, open, doliveirakn): Allows associations to be automatically preloadable.","names id, changes its file (266 open PRs name it): rails/rails#45305 (PR, open, fatkodima): Add foreign key in the same statement as adding a column for PostgreSQL","names id, changes its file (266 open PRs name it): rails/rails#56614 (PR, open, dan1d): Raise UnknownPrimaryKey for writes without primary key","names id, changes its file (266 open PRs name it): rails/rails#46214 (PR, open, r7kamura): Add `ActiveRecord::Persistence#exists?`","names primary_key, changes its file (23 open PRs name it): rails/rails#53454 (PR, open, andriy-baran): Allow user to specify which columns should be loaded for preloaded associations"]}
passes:
  - {reviewer: thomas, head: "c91453b47f4adafa39865c3ac5caeec1b245433c", date: 2027-01-02, verdict: approve, open: "standing approval for reviewed Rails bug fixes (DECISIONS). He has not read this diff"}
  - {reviewer: opus, orb: "TU-035P7OcSVCjZ8boa5TFpDY", head: "4525fc04de", date: 2027-01-02, verdict: changes, open: "text only; found that new keeps ignoring an added type column"}
  - {reviewer: opus, orb: "TU-035P7OcSVCjZ8boa5TFpDY", head: "ba96a90002", date: 2027-01-02, verdict: changes, open: "a late reader of attribute_names stores the old names. OpenAI's safety check refused Astra's review of this head and the one before"}
  - {reviewer: astra, orb: "TU-035P8JFNZzhOjExEvJ5Iqy", head: "1583e95bda", date: 2027-01-02, verdict: changes, open: "the monitor in attribute_names can deadlock; replacement adopted"}
  - {reviewer: opus, orb: "TU-035P8JGpMH4GXOJnZZM8q9", head: "1583e95bda", date: 2027-01-02, verdict: changes, open: "the same deadlock; its lock-free form not taken, attribute_names was about four times slower"}
  - {reviewer: astra, orb: "TU-035P8JFNZzhOjExEvJ5Iqy", head: "bbcc6604f0", date: 2027-01-02, verdict: changes, open: "copied classes share the names; also wanted a guard for inherited before super"}
  - {reviewer: opus, orb: "TU-035P8JGpMH4GXOJnZZM8q9", head: "bbcc6604f0", date: 2027-01-02, verdict: changes, open: "copied classes share the names; replacement adopted"}
  - {reviewer: astra, orb: "TU-035P8JFNZzhOjExEvJ5Iqy", head: "c91453b47f4adafa39865c3ac5caeec1b245433c", date: 2027-01-02, verdict: approve, open: "withdrew the guard; one comma in the commit message"}
  - {reviewer: opus, orb: "TU-035P8JGpMH4GXOJnZZM8q9", head: "c91453b47f4adafa39865c3ac5caeec1b245433c", date: 2027-01-02, verdict: approve, open: "corrections to the item and README only, applied"}
---

# Fix `new` after a model is reset while another thread loads it

On main, a model can keep state from its old columns when one thread resets it while another one loads its schema. For example, a process with several threads resets the model, adds a `type` column and resets the model again:

```ruby
User.new(type: "Admin").class # => User
```

Saving that record skips `Admin`'s validations and callbacks.

Since #59530, a reset waits for a running load before it clears the schema context. But it cleared the optimized `new`, `attribute_names` and the flag for the `load_schema!` hooks before it waited, so they could be set again from the old columns. With a dropped column left in `attribute_names`, every `User.new` could raise an `ArgumentError`.

This clears them together with the context, after the wait. Each reset also gets a new cache for the attribute names, so a reader that started earlier can't store the old names in it, and a copied class gets its own.

## For Thomas

What breaks: Rails remembers what the columns of a table look like. After a column changes, a program tells Rails to look again. If another part of the same program is just reading the columns at that moment, Rails keeps some of what it had worked out from the old ones. If the new column says which kind of record a row is, Rails then ignores it while creating one: a new admin is saved as an admin, but without the checks for admins. If a column was removed, creating any record can fail.

What changes: Rails now forgets these things after the other reader has finished, together with the columns.

Why it is safe: the same things are forgotten as before, only after the other reader has finished, and nothing waits that didn't wait before. It takes a program that looks at the table again both before and after the change. In our tests the released version didn't create the wrong kind of record, but it usually kept all the old columns.
