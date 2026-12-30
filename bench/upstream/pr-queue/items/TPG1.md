---
id: TPG1
repo: rails/rails
kind: fix
area: "Active Record, PostgreSQL schema"
reviewer:
branch: postgresql-temporary-tables
head: "32d8d50176c011dbe1da4be0c781873607889221"
base: main
built_on: "b5516ad574"
introduced_by: 58421
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression, PostgreSQL: primary_key is nil for a temporary table, and columns, primary_key and models describe the permanent table when a temporary one hides it. 8.1 reads both right, but not the indexes and constraints of temporary tables. Ordinary code: import jobs with create_table temporary: true."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "", ran: [], skipped: []}
state: held
note: "2026-12-30: Held, do not open 32d8d50176: the readers also feed the schema dumper and the schema cache, and main is right there where 8.1 and this fix are wrong. A complete fix has to qualify the names in the dumper, skip hidden tables in the cache and keep explicit schemas on the catalog lookup; the review has tested code for the first and last. Little gain: a model on a temporary table with an id key works on main. found by comparing the schema readers on 8-1-stable and main (temporary_tables.rb). 58421 changed the primary key, 58494 the columns. The index and constraint readers missed temporary tables on 8.1 too, unless pg_temp is on the search path; 58795 only made them agree on one table. Difference from 8.1 with the fix: indexes and constraints of temporary tables and of system tables such as pg_class are found now. Not covered: connection.insert into a temporary table returns nil on main and the id on 8.1, because 56727 reads the primary key from the schema cache, which skips what data_source_exists? does not find; and a model on a temporary table gets no primary key from the cache on either version when its key is not id. table_comment of a temporary table still reads the permanent one, as on 8.1."
ownership: {date: 2026-12-30, checked: ["open PRs and issues naming temporary PostgreSQL tables, to_regclass or the PostgreSQL column query"], hits: ["48117 by rschellhorn, open since 2023, upsert into temporary tables; different code"]}
passes:
  - {reviewer: astra, orb: TU-035NodCRPENkmZFmOXzksQ, head: "32d8d50176c011dbe1da4be0c781873607889221", date: 2026-12-30, verdict: changes, open: "schema dumps and the dumped schema cache describe a temporary table that hides a permanent one, where main describes the permanent one; reads with an explicit schema raise without USAGE on it; the text overstates which tables are affected"}
---

# Resolve temporary PostgreSQL tables in the schema readers again

On main, a temporary table that has the same name as a permanent one is read as the permanent one:

```ruby
create_table(:orders, temporary: true) { |t| t.string :extra }
Order.reset_column_information
Order.create!(extra: "x") # => unknown attribute 'extra'
```

When there is no permanent table, `primary_key` returns nil even if the temporary table has a primary key.

The batched readers from #58421 and #58494 look names up in `current_schemas(false)`, which omits the implicit temporary schema. Rails 8.1 used `regclass` for columns and primary keys.

Resolve the names with `to_regclass`. The index and constraint readers now describe the same table as `columns`.

## For Thomas

What breaks: PostgreSQL lets a session create a temporary table that hides a real one with the same name. On Rails main, Rails reads the columns of the hidden one.

What changes: Rails lets PostgreSQL decide which table a name means, as it did in 8.1.

How likely people hit it: rarely, in import scripts and jobs that work with temporary tables. A temporary table with a primary key other than id has no primary key on main, which breaks models on it.
