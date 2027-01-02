---
id: ECL1
repo: rails/rails
kind: fix
area: "Active Record, encryption"
reviewer: "byroot (43009)"
branch: encrypted-column-size-per-class
head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8"
base: main
built_on: "003a7d3349534186021b5824c2fa4ccef953ab76"
introduced_by: f0fe547e20
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-9691-7066-9822-3e337921311c
evidence: [bench/upstream/ecl1]
impact: "After a migration widens an encrypted column or changes it to text and calls reset_column_information, the old limit can still reject valid values. A subclass with its own table also gets its parent's limit. Each schema load of each class in an STI chain can add another copy of the same error. Form builders can pick an obsolete maxlength. After a column is narrowed, the first valid? can accept a value assigned before the reset. Active Record 8.1.4.1 also has these problems and can save that value."
rank: 16
risky: true
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; CHANGELOG entry on top for a behaviour change"
ci: {head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8", base: "003a7d3349534186021b5824c2fa4ccef953ab76", ran: ["coordinator, this head on base, sqlite3: encryptable_record_test.rb 109 runs, no failures; without the lib change 7 failures and 1 error", "The runs below are from cca7adef77, whose code diff is identical", "bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0: 11907 runs, no failures, 61 skips", "ARCONN=ADAPTER bundle exec ruby -Itest test/cases/encryption/encryptable_record_test.rb in activerecord, merged into base, for sqlite3, postgresql (17), mysql2 and trilogy (MariaDB 11.8.10): 109 or 110 runs, no failures; without the lib change 7 failures and 1 error on each", "script/min-versions with the same file: SQLite 3.37.2 and 3.46.1, PostgreSQL 10.21, MySQL 5.7.9, Ruby 3.3.5, no failures", "encryption Ractor tests: 13 runs, no failures", "bundle exec rubocop on the changed Ruby files"], skipped: ["the full postgresql, mysql2, trilogy and sqlite3_ractor suites", "the full suite on main 003a7d3349 and on the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2027-01-02 (CHANGELOG rebase): rebuilt on main 003a7d3349 from cca7adef77 with script/pr-queue rebase; code diff identical, CHANGELOG entry on top of the base's; messages, authors and author dates kept, committer Thomas, no trailers. Force-pushed with a lease on cca7adef77. 2027-01-02: approved by Astra (thermos) and Opus on cca7adef77, queued by the coordinator after the CHANGELOG rebase. Neon failed four times (no device has Amp open to run Gemini), so Opus takes its place. Each reviewer wrote part of the code: the schema context comparison is Astra's and Opus reviewed it. Two optional tests are left out because they make a new head: recursive-reset-test.patch in the evidence, and a loaded parent in the test of a subclass with its own table. Open rails/rails 46205 moves the same load_schema! hook but doesn't fix this. ecl1.patch in limits_audit is the old second form. Risk to review: validations are added and removed while a class loads its schema."
ownership: {date: 2027-01-02, checked: ["open PRs cross-referencing #43009","open PRs naming kind, encrypted_column_size_validators, add_column_size_callback, add_length_validation_for_encrypted_columns, validate_column_size, validate_encrypted_column_sizes that change activerecord/CHANGELOG.md, activerecord/lib/active_record/encryption.rb, activerecord/lib/active_record/encryption/column_size_validator.rb, activerecord/lib/active_record/encryption/encryptable_record.rb"], hits: ["names kind, changes its file (72 open PRs name it): rails/rails#60402 (PR, open, gmcgibbon): Group Arel SQL fragments in `WhereClause` like other SQL literals","names kind, changes its file (72 open PRs name it): rails/rails#61205 (PR, open, mansur-akhmadi): Recognize all PostgreSQL default expressions","names kind, changes its file (72 open PRs name it): rails/rails#58962 (PR, open, diegoDrp-Dev): Validate update_only: and array elements in returning: for insert_all/upsert_all","names kind, changes its file (72 open PRs name it): rails/rails#54786 (PR, open, francktrouillez): Make `belongs_to` association with `optional: true` necessary when using inverse associations with `dependent: :nullify`","names kind, changes its file (72 open PRs name it): rails/rails#56095 (PR, open, kinoppyd): Add class option `primary_key_default` for migration and model generator","names kind, changes its file (72 open PRs name it): rails/rails#50156 (PR, open, edwinv): Introduce ActiveRecord:Errors registry for error translations","names kind, changes its file (72 open PRs name it): rails/rails#51354 (PR, open, stevecrozz): Add ability to prevent access to a database","names kind, changes its file (72 open PRs name it): rails/rails#46205 (PR, open, bf4): Define after_schema_load_callbacks","names kind, changes its file (72 open PRs name it): rails/rails#58142 (PR, open, saleh-alhaddad): fix exists method with composite primary key","names kind, changes its file (72 open PRs name it): rails/rails#40401 (PR, open, agrobbin): Add `prepend_order` as a new query method to prepend the specified order onto any existing order","names kind, changes its file (72 open PRs name it): rails/rails#48305 (PR, open, 97jaz): Add syntax for CTE materialization hint to ActiveRecord","names kind, changes its file (72 open PRs name it): rails/rails#44079 (PR, open, codeodor): Fix #43978 migrations on multidb","names kind, changes its file (72 open PRs name it): rails/rails#55911 (PR, open, shetty-tejas): Feature Proposal: Enable Custom Validation Contexts","names kind, changes its file (72 open PRs name it): rails/rails#51738 (PR, open, natematykiewicz): Added option to validate which models are allowed to be associated to a polymorphic belongs_to","names kind, changes its file (72 open PRs name it): rails/rails#56179 (PR, open, zzak): Use event reporter for active_record.deprecated_association"]}
passes:
  - {reviewer: thomas, head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8", date: 2027-01-02, verdict: approve, open: "standing approval for reviewed Rails bug fixes (DECISIONS); he allowed larger PRs on 2027-01-01. He has not read this diff"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8", date: 2027-01-02, verdict: approve, open: "carried by coordinator from cca7adef77: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 003a7d3349"}
  - {reviewer: thermos-astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8", date: 2027-01-02, verdict: approve, open: "carried by coordinator from cca7adef77: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 003a7d3349"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "5042c91248ac1b405076dfc2bc65623c3e0b39d8", date: 2027-01-02, verdict: approve, open: "carried by coordinator from cca7adef77: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 003a7d3349"}
  - {reviewer: astra, orb: "TU-035P2tGcGJrsBDZtkCFkzy", head: "3f4b8a235f", date: 2027-01-01, verdict: changes, open: "accepted too long values that base rejects; removed an application's validator"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "ab64891968", date: 2027-01-01, verdict: changes, open: "two threads in the first load let too long values through. OpenAI's safety check refused Astra's review of this head twice"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "87c3882504", date: 2027-01-01, verdict: changes, open: "accepted too long values; wrong validators_on after copying a class"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "87c3882504", date: 2027-01-01, verdict: changes, open: "the first valid? after a reset still used the old limit"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "e58e4ab87a", date: 2027-01-01, verdict: changes, open: "clear_validators! in the parent removed the subclass's check"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "78e77925ed", date: 2027-01-01, verdict: changes, open: "a copied class lost its limit"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "78e77925ed", date: 2027-01-02, verdict: changes, open: "loading the schema called the application's own validate class method"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "482db7b1ff", date: 2027-01-02, verdict: changes, open: "a copied class saved a too long value"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "482db7b1ff", date: 2027-01-02, verdict: approve, open: ""}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "484dafabe8", date: 2027-01-02, verdict: changes, open: "built the validators on every validation; a model's own send class method could disable the check"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "484dafabe8", date: 2027-01-02, verdict: approve, open: ""}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "8accce7752", date: 2027-01-02, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "8accce7752", date: 2027-01-02, verdict: changes, open: "a reset that overlaps a load left the old limit stored"}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "a42bc121a6", date: 2027-01-02, verdict: changes, open: "stored limits outlived their schema while a parent's reset was still reaching the subclasses"}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "a42bc121a6", date: 2027-01-02, verdict: approve, open: ""}
  - {reviewer: astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "cca7adef7767b5f44f71ad307622f0b23c17c06a", date: 2027-01-02, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035P3LFRQL5xtNbgPUslpc", head: "cca7adef7767b5f44f71ad307622f0b23c17c06a", date: 2027-01-02, verdict: approve, open: "in Neon's place; optional test for the recursive reset, not added"}
  - {reviewer: thermos-astra, orb: "TU-035P4AthOnTUazajeYuRu0", head: "cca7adef7767b5f44f71ad307622f0b23c17c06a", date: 2027-01-02, verdict: approve, open: "impact and the Simple Form links corrected in the item; optional: load the parent first in the test of a subclass with its own table"}
---

# Validate encrypted columns with the current limit of their own table

After a migration widens an encrypted column, the same process still rejects longer values, even after `reset_column_information`:

```ruby
class User < ActiveRecord::Base
  encrypts :phone
end

user = User.create!(phone: "1")
change_column :users, :phone, :string, limit: 510 # was 255
User.reset_column_information
user.update!(phone: "1" * 300)
# => Validation failed: Phone is too long (maximum is 255 characters)
```

With `encrypts`, a class adds a length validation each time it loads its schema, but never removes the previous one. Subclasses also inherit the validation of their parent. A subclass with its own table gets the limit of the parent's table too, and one with the same table reports the same error twice.

Each encrypted column is now checked once, with the current limit of the record's own class. Loading the schema puts that limit last in `validators_on`, after the length validations declared in the model. [Simple Form 5.4.1](https://github.com/heartcombo/simple_form/blob/2df5c7df85e0ae01d1bd781df9b3689828a15713/lib/simple_form/helpers/validators.rb#L40-L42) uses the first length validation for [`maxlength`](https://github.com/heartcombo/simple_form/blob/2df5c7df85e0ae01d1bd781df9b3689828a15713/lib/simple_form/components/maxlength.rb#L18-L29).

The automatic length validators are no longer callbacks themselves, so passing one to `skip_callback` raises `ArgumentError` by default.

## For Thomas

What breaks: Rails checks that a value fits into an encrypted column. When the column is made larger in a migration, the same process keeps checking against the old size and rejects values that would fit. The same happens when a subclass has its own table with a larger column.

What changes: each class has one such check, with the size its own column has now.

Why it is safe: a value that is too long for the column is still rejected in every case we tried, and validations written in the model aren't touched.
