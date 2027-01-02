---
id: TPG1
repo: rails/rails
kind: fix
area: "Active Record, PostgreSQL schema"
reviewer:
branch: postgresql-temporary-primary-key-held
head: "5daa12725b7155730ef65e990d00029863826900"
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
ci: {head: "5daa12725b7155730ef65e990d00029863826900", base: "789de24219c651d2d425fbf6b7985708c5047858", ran: ["script/min-versions on PostgreSQL 10.21, adapter, schema, primary key and schema dumper files: 397 runs, no new failures", "bundle exec rake test:postgresql in activerecord, Ruby 4.1.0, PostgreSQL 17.12: 13,047 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other Ruby and PostgreSQL versions of the CI matrix"]}
state: held
note: "2027-01-01: Held, do not open 5daa12725b or any earlier head. On one connection, a temporary table made under a transaction-local search path leaves its key in the schema cache, and update! of one permanent row then changes all three (pg_one_connection.rb); main raises, 8.1 changes the right row. Seven heads failed this way or a similar one, see the README of schema_reader_fixes. What is left to gain is small: models and inserts would not improve, only code that calls connection.primary_key itself. A safe fix needs the cache to keep reading keys as on main: Astra tried an adapter method primary_key_for_schema_cache in memory, which also has to go through the Ractor proxy. Not built. Reopen it if someone reports the regression. Fork branches with unsafe heads: postgresql-temporary-tables, postgresql-temporary-tables-complete, postgresql-temporary-primary-key, postgresql-temporary-primary-key-held."
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #58421","open PRs naming resolved_tables, fetch_primary_keys that change activerecord/lib/active_record/connection_adapters/postgresql/schema_statements.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035P3ElTevM22fXW8Fl4xg, head: "5daa12725b7155730ef65e990d00029863826900", date: 2027-01-01, verdict: changes, open: "a temporary key left in the schema cache makes update! change several permanent rows, on one connection; text approved"}
  - {reviewer: opus, orb: TU-035P3cmzU8hvxuffo4qdNe, head: "5daa12725b7155730ef65e990d00029863826900", date: 2027-01-01, verdict: approve, open: "in place of Neon; knew the cache case only between connections with different search paths, and accepted it"}
  - {reviewer: opus, orb: TU-035P3cmzU8hvxuffo4qdNe, head: "85abfdf880eecb7df184f26070d6dfb993956966", date: 2027-01-01, verdict: changes, open: "the sort key slowed every batched reader on long search paths; a temporary key can reach the cache"}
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

Since #58421, it looks for the table in `current_schemas(false)`, which leaves out the temporary schema unless it is on the search path. Now it also looks in the implicit schemas, after the others, and accepts `pg_temp.imports`. System tables such as `pg_class` have their key again too.

On the default search path, a name that a permanent and a temporary table share still means the permanent one, as in the other batched readers. On 8.1 it meant the temporary one.

## For Thomas

What breaks: PostgreSQL lets a session create temporary tables. On Rails main, Rails no longer finds their primary key. When a temporary table has the same name as a real one, Rails main reads the real one, where 8.1 read the temporary one.

Why we hold it: Rails remembers each table's key and shares that between all connections. Every version of the fix let a temporary table's key get in there in some rare case, and then saving one record changed several. Rails main raises an error there, which is better.

How likely people hit the regression: rarely, in import scripts and jobs that work with temporary tables.
