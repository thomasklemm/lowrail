---
id: TPG1
repo: rails/rails
kind: fix
area: "Active Record, PostgreSQL schema"
reviewer:
branch: postgresql-temporary-primary-key
head: "85abfdf880eecb7df184f26070d6dfb993956966"
base: main
built_on: "789de24219"
introduced_by: 58421
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-86fb-7055-8921-33436d71603e
evidence: [bench/upstream/schema_reader_fixes, bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression, PostgreSQL: primary_key is nil for a temporary table. 8.1 finds it. Ordinary code: import jobs with create_table temporary: true that ask for the key."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "85abfdf880eecb7df184f26070d6dfb993956966", base: "789de24219c651d2d425fbf6b7985708c5047858", ran: ["bundle exec rake test:postgresql in activerecord, Ruby 4.1.0, PostgreSQL 17.12: 13,047 runs, 0 failures", "script/min-versions on PostgreSQL 10.21, adapter, schema, primary key and schema dumper files: 397 runs, no new failures", "both new tests fail on the base", "bundle exec rubocop on the changed files"], skipped: ["the other Ruby and PostgreSQL versions of the CI matrix"]}
state: in-review
note: "2027-01-01: Fixes half of the regression, replaces 32d8d50176. A temporary table that hides a permanent one stays as on main, unlike 8.1: every head that followed it gave other connections wrong IDs, changed a wrong row or reached a wrong index (README of schema_reader_fixes). The cases that force this are in the schema cache, which connections share. Still open: connection.insert into a temporary table returns nil on main and with the fix, the id on 8.1 (56727). The fork also has postgresql-temporary-tables-complete at 0839301fc0, an abandoned head that returns wrong IDs; do not open it. The coordinator has to run the tests on the Rails main of the day and get the thomas pass."
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #58421","open PRs naming resolved_tables, fetch_primary_keys that change activerecord/lib/active_record/connection_adapters/postgresql/schema_statements.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035P3ElTevM22fXW8Fl4xg, head: "85abfdf880eecb7df184f26070d6dfb993956966", date: 2027-01-01, verdict: approve, open: "code, tests, commit message and PR text"}
  - {reviewer: astra, orb: TU-035P3ElTevM22fXW8Fl4xg, head: "0839301fc0f5999cb4925650fee4457ba11bcbda", date: 2027-01-01, verdict: changes, open: "approved first, withdrawn: an insert on another connection can return the wrong ID"}
  - {reviewer: astra, orb: TU-035NodCRPENkmZFmOXzksQ, head: "32d8d50176c011dbe1da4be0c781873607889221", date: 2026-12-30, verdict: changes, open: "schema dumps and the dumped schema cache describe a temporary table that hides a permanent one, where main describes the permanent one; reads with an explicit schema raise without USAGE on it; the text overstates which tables are affected"}
---

# Return the primary key of a temporary PostgreSQL table again

On main, `primary_key` returns nil for a temporary PostgreSQL table:

```ruby
connection.create_table(:imports, temporary: true)
connection.primary_key("imports") # => nil, "id" on 8.1
```

Since #58421, it looks for the table in `current_schemas(false)`, which leaves out the temporary schema unless it is on the search path. Now it also looks in the implicit schemas, after the others, and accepts `pg_temp.imports`.

On the default search path, a name that a permanent and a temporary table share still means the permanent one, unlike on 8.1. Connections share the schema cache, where the temporary table's key would be wrong for the others.

## For Thomas

What breaks: PostgreSQL lets a session create temporary tables. On Rails main, Rails no longer finds their primary key.

What changes: Rails finds it again.

What stays different from 8.1: when a temporary table has the same name as a real one, Rails main reads the real one. We leave that, because Rails shares what it knows about tables between all connections. In earlier versions of this fix, other connections then got wrong IDs, or Rails changed the wrong row.

How likely people hit it: rarely, in import scripts and jobs that work with temporary tables.
