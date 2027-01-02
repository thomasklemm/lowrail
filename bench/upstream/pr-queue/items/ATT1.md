---
id: ATT1
repo: rails/rails
kind: fix
area: "Active Record, SQLite schema"
reviewer:
branch: sqlite-schema-readers-attached
head: "1ef43dcfdda3dff6e11ce38b93456c133184563a"
base: main
built_on: "789de24219"
introduced_by: 58498
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-86fb-7055-8921-33436d71603e
evidence: [bench/upstream/schema_reader_fixes, bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression, SQLite: columns, primary_key and models raise for a table of an attached database and for sqlite_master, and the schema dump raises while a database with a table is attached. 8.1 works. Ordinary code: an app that attaches an archive or cache database in an initializer or a script."
rank: 15
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "1ef43dcfdda3dff6e11ce38b93456c133184563a", base: "2146679f8f58459e0da0906b78528bf4c6819b63", ran: ["sqlite3_adapter_test.rb merged into 2146679f8f: 132 runs, 0 failures; without the fix nine of them fail", "on the head itself, built on 789de24219: bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0, SQLite 3.53.1: 11,903 runs, 0 failures", "script/min-versions on SQLite 3.37.2 and 3.46.1, adapter, schema dumper and migration files: 252 runs each, no new failures", "the seven new tests and the two changed SQL-log tests fail on the base", "bundle exec rubocop on the changed files"], skipped: ["the other Ruby versions and sqlite3_mem of the CI matrix"]}
state: reviewed
note: "2027-01-02: queued by the coordinator, who ran the adapter test file merged into 2146679f8f (130 runs green; 9 of them fail without the fix) and a model, indexes and a dump on an attached table. 2027-01-01: Complete fix built, replaces d3e120baca. The coordinator has to run the tests on the Rails main of the day and get the thomas pass. Larger than the readers because altering methods reach attached tables once they are readable: without the guards change_column_default moves the table to main and remove_index can drop an index of another table. Costs, rough: indexes of one table 2.3 to 9-10 ms with 2,000 tables, a schema dump 540-555 to 630-655 ms. Accepted: a table named pragma_index_info breaks indexes; many names in the wrong case in one call are slow (20,000 upcased names 67 s, exact ones 1.5 s). Reviewers suggested but did not require a test that replaces the NOCASE collation."
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #58498","open PRs naming read_schema_metadata, schema_creation, by_stored_name, read_tables, resolved_tables, database_for, fetch_indexes, attached_database_for, index_details, remove_index that change activerecord/lib/active_record/connection_adapters/sqlite3/schema_dumper.rb, activerecord/lib/active_record/connection_adapters/sqlite3/schema_statements.rb, activerecord/lib/active_record/connection_adapters/sqlite3_adapter.rb"], hits: []}
passes:
  - {reviewer: thermos-astra, orb: TU-035P3EjC1JoR3qY5OgHf2e, head: "1ef43dcfdda3dff6e11ce38b93456c133184563a", date: 2027-01-01, verdict: approve, open: "fifth round of one review that began as a thermos review of 50219987ad; text approved with one sentence replaced, adopted"}
  - {reviewer: opus, orb: TU-035P3cl6hmLbQ5NrIXtP1v, head: "1ef43dcfdda3dff6e11ce38b93456c133184563a", date: 2027-01-01, verdict: nits, open: "in place of Neon, which could not run; a test with a replaced NOCASE; slow for thousands of names in the wrong case"}
  - {reviewer: thermos-astra, orb: TU-035P3EjC1JoR3qY5OgHf2e, head: "7ff8bf8e6d323b911cf5ef81f97b94870574408d", date: 2027-01-01, verdict: changes, open: "with the ICU extension, lower() made a rebuild use the constraints of another table"}
  - {reviewer: astra, orb: TU-035NodAalhFjC1t2ezsXJE, head: "d3e120baca0dc74c57cd156da548c74d046732b7", date: 2026-12-30, verdict: changes, open: "the fix lets a table rebuild move an attached table into the main database and drop its indexes and foreign keys, and a schema dump leaves both out; four readers and a guard would have to change"}
  - {reviewer: thomas, head: "1ef43dcfdda3dff6e11ce38b93456c133184563a", date: 2027-01-02, verdict: approve, open: "standing approval for reviewed Rails bug fixes (DECISIONS); he allowed larger PRs on 2027-01-01. He has not read this diff"}
---

# Read tables of attached SQLite databases in the schema readers again

Since #58498 (unreleased), a model can't use a table that is only in an attached SQLite database, and dumping the schema raises:

```ruby
connection.execute "ATTACH 'archive.sqlite3' AS archive" # has a table old_orders
connection.columns("old_orders") # => Could not find table 'old_orders'
```

SQLite also looks for an unqualified name in attached databases. The batched readers now look there for names missing from the main and temporary databases. `indexes` and `remove_index` now use the database of the table. Until now, `indexes` mixed up the columns of two indexes with the same name in the main and the temporary database.

Changes that rebuild the table, such as `change_column_default`, still raise for an attached table. Rails 8.1 moved it to the main database. Renaming an attached table or its columns works, and keeps the index names.

## For Thomas

What breaks: SQLite can open a second database file next to the first one. On Rails 8.1 you can use its tables like your own. On Rails main, Rails says the table doesn't exist.

What changes: when Rails doesn't find a table in the main file or among the temporary tables, it now looks in the other open files. Some changes to such a table still raise an error, because Rails would have to rebuild the table and would put it into the wrong file. Rails 8.1 did that silently.

How likely people hit it: rarely, only apps that attach a second SQLite file.
