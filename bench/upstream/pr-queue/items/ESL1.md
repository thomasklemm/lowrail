---
id: ESL1
repo: rails/rails
kind: docs
area: "Active Record enums, Rails 8.2 upgrade guide"
reviewer: "rafaelfranca (#54605)"
thread: T-01a2d33a-cfa9-77de-9eac-698b8aaadc54
branch: thomasklemm/enum-mapping-loads-schema
head: "0852cc86788880414bc15fc18e18242cd43bc255"
base: main
built_on: "789de24219c651d2d425fbf6b7985708c5047858"
introduced_by: 54605
tracker: [rails/rails#61208]
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #54605","open PRs naming enum that change activerecord/lib/active_record/enum.rb, guides/source/upgrading_ruby_on_rails.md","rails/rails#61208 and what references it"], hits: ["names enum, changes its file (17 open PRs name it): rails/rails#58030 (PR, open, bogdan): Add boolean argument to enum-generated scopes","names enum, changes its file (17 open PRs name it): rails/rails#58210 (PR, open, rafael-pissardo): Fix uniqueness validation raising on invalid enum scope values","names enum, changes its file (17 open PRs name it): rails/rails#57062 (PR, open, silenceu): Fix enum default: preventing scoped association build from applying scope value","names enum, changes its file (17 open PRs name it): rails/rails#56113 (PR, open, QWYNG): Add configuration option for negative scopes to include records with nil values","tracker: rails/rails#61208 (open): Reading an array enum's mapping in the class body needs the database with the 8.2 defaults"]}
depends_on: []
stacked_on:
alternative_of:
impact: "With the 8.2 defaults, a model that reads an array enum's mapping in the class body (validates :role, inclusion: { in: roles.keys }) needs the database and the table at boot, for integer columns too; 8.1 doesn't. A GitHub code search of 645 model files found 76 that do this in a validation, forks and small apps included. Docs only: no code change found is exact (bench/upstream/enum_schema_load/README.md)."
evidence: [bench/upstream/enum_schema_load, bench/upstream/enum_schema_load/wider.md]
rank: 5
risky: false
contributing: "one commit that says what and why and names the issue; docs changes need no test and no CHANGELOG entry and carry [ci skip] in the title; no CLA"
ci: {head: "0852cc86788880414bc15fc18e18242cd43bc255", base: "789de24219c651d2d425fbf6b7985708c5047858", ran: ["bundle exec rubocop activerecord/lib/active_record/enum.rb guides/source/upgrading_ruby_on_rails.md", "cd guides && bundle exec rake guides:lint:mdl", "cd guides && bundle exec rake guides:lint:check_links", "enum_test.rb plus the adapter's enum test with ARCONN=sqlite3, postgresql, mysql2 and trilogy: 127, 149, 132 and 132 runs, all green, the same on base"], skipped: ["full Active Record and Railties suites: only comments and a guide change"]}
state: held
pr:
note: "HELD UNTIL 2027-01-04, approved by Thomas. On that day check rails/rails 61208 again: if saiprasadveluru139 or anyone else has a PR or is posting findings, tell Thomas and do not open; otherwise set state reviewed, recheck on current main and open it when a slot is free. 2027-01-01 (later): Thomas allowed a larger PR, so a code fix was tried again: the plain Hash stays and only the failing lookup returns a stand-in that knows the names. It boots and all reads in C are right or raise, but a stand-in kept in a constant silently fails Hash === once the table exists (case/when, deep_symbolize_keys), and the boot still waits for the database. Docs-only head kept; patch and results in bench/upstream/enum_schema_load/README.md. 2027-01-01: built at Thomas's request, not opened. saiprasadveluru139 wrote on the issue on 2026-12-30 that he would like to take it and would post his findings first; checked 2027-01-01 22:22 UTC: nothing since, no PR by anyone. The 54605 commit says 'defined_enums and the pluralized class method return the mapping, loading the schema for these enums', so the lookup is intended; neither it nor the PR discussion mentions class bodies or boot."
passes:
  - {reviewer: astra, orb: TU-035P1ktRPRyVny3NMi9Bdn, head: "6acb6fce268864b93f9fd904bde09bbef58521cc", date: 2027-01-01, verdict: changes, open: "The lambda this head recommended fails in an abstract parent (TableNotSpecified) and in another Ractor, and turns validators_on options[:in] into a Proc, which client_side_validations 25.0.0 skips. 'Raises' was too strong: an unchecked schema cache dump boots. All fixed; abstract, Ractor, options and dump cases reproduced, the gem case not."}
  - {reviewer: neon, orb: TU-035P1rIF99tFbXz4jE17rq, head: "6acb6fce268864b93f9fd904bde09bbef58521cc", date: 2027-01-01, verdict: changes, open: "Agrees that no code change is exact; its own frozen proxies still fail 3 of 35 reads, its Hash subclass 11. Two existing sentences contradicted the note ('not affected' in the guide, the defined_enums comment). Fixed."}
  - {reviewer: astra, orb: TU-035P1ktRPRyVny3NMi9Bdn, head: "602fe94238e66dc5ba60fcfedd3c1d00f0621d82", date: 2027-01-01, verdict: nits, open: "Shared %w constant matches the 8.1 result in 1,152 pairs. Two wording nits, adopted."}
  - {reviewer: neon, orb: TU-035P1rIF99tFbXz4jE17rq, head: "602fe94238e66dc5ba60fcfedd3c1d00f0621d82", date: 2027-01-01, verdict: nits, open: "Readers with only integer columns would stop before the note, so it got its own heading; the API note names the table too. Not adopted as rare: option toggled after the declaration, constant inside a concern's included block."}
  - {reviewer: astra, orb: TU-035P1ktRPRyVny3NMi9Bdn, head: "0852cc86788880414bc15fc18e18242cd43bc255", date: 2027-01-01, verdict: approve, open: "No findings on code comments, guide, commit message and body."}
  - {reviewer: neon, orb: TU-035P1rIF99tFbXz4jE17rq, head: "0852cc86788880414bc15fc18e18242cd43bc255", date: 2027-01-01, verdict: approve, open: "No findings."}
  - {reviewer: thomas, head: "0852cc86788880414bc15fc18e18242cd43bc255", date: 2027-01-01, verdict: approve, open: "told the coordinator to follow its recommendation: queue it and open it from 2027-01-04 at the earliest"}
---

# Document that reading an array enum's mapping loads the schema [ci skip]

Fixes #61208.

With `enum_array_uses_column_type`, the default for new applications, `User.roles` loads the schema to choose between names and positions. Reading it in the class body, as in `validates :role, inclusion: { in: roles.keys }`, can keep an application from booting without the database or the table, even if the column is an integer. With the 8.1 defaults it doesn't.

Only the values depend on the column type, but `{}.merge(User.roles)` and `{ **User.roles }` can read the mapping without calling a method on it, so a Hash can't load them later, and a proxy wouldn't match `case ... when Hash`.

The upgrade guide and the API documentation now explain the schema lookup, and the guide shows how to validate the names without reading the mapping.

## For Thomas

`User.roles` has to know the column type to say whether `admin` means `"admin"` or `1`, so it asks the database, also when a model only wants the names while the app boots. Rails can't hand out a Hash that asks later: Ruby copies a Hash's contents directly when you merge or splat it, so the app would silently get placeholders instead of values. So the PR changes no behaviour. It says so in the upgrade guide and shows the fix for an app: put the names in a constant and use it for the enum and the validation.

The [separate fork experiment](../../enum_schema_load/wider.md) changes the public type instead. It boots offline, but `deep_merge` silently drops keys. Keep the docs head and hold unchanged.
