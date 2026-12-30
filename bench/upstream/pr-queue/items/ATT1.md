---
id: ATT1
repo: rails/rails
kind: fix
area: "Active Record, SQLite schema"
reviewer:
branch: sqlite-attached-tables
head: "d3e120baca0dc74c57cd156da548c74d046732b7"
base: main
built_on: "b5516ad574"
introduced_by: 58498
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression, SQLite: columns, primary_key and models raise for a table of an attached database and for sqlite_master, and the schema dump raises while a database with a table is attached. 8.1 works. Ordinary code: an app that attaches an archive or cache database in an initializer or a script."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "", ran: [], skipped: []}
state: held
note: "2026-12-30: Held, do not open d3e120baca: with it, change_column_default or remove_column on an attached table moves the table into the main database and loses its index and foreign keys (attached_rebuild.rb). 8.1 moves it too but keeps them; main refuses with an error, which is safer. A complete fix also needs the index and foreign key readers and a guard in alter_table; too much for how rarely apps attach a database. The review has replacement code. found by comparing the schema readers on 8-1-stable and main (attached.rb). With the fix every name 8.1 could read gives the same answer; dotted names such as other.widgets still raise, on 8.1 as a syntax error and on main as a missing table. One more query for each table that does not exist. indexes, foreign_keys and check constraints were not compared for attached tables. Earlier reviews of our schema work called attached-only tables an existing boundary; 8.1 reads them. Open PR 57337 attaches the databases of other models automatically and does not touch these readers, but it would need them."
ownership: {date: 2026-12-30, checked: ["open PRs and issues naming attached SQLite databases or the SQLite column pragma"], hits: ["57337 by npezza93, open since May, attaches databases automatically; different change"]}
passes:
  - {reviewer: astra, orb: TU-035NodAalhFjC1t2ezsXJE, head: "d3e120baca0dc74c57cd156da548c74d046732b7", date: 2026-12-30, verdict: changes, open: "the fix lets a table rebuild move an attached table into the main database and drop its indexes and foreign keys, and a schema dump leaves both out; four readers and a guard would have to change"}
---

# Read tables of attached SQLite databases in the schema readers again

Since #58498 (unreleased), a model can't use a table from an attached SQLite database, and dumping the schema raises while such a database is attached:

```ruby
connection.execute "ATTACH 'archive.sqlite3' AS archive" # has a table old_orders
connection.columns("old_orders") # => Could not find table 'old_orders'
```

SQLite looks for `old_orders` in attached databases too, but the batched query joins `sqlite_master` and `sqlite_temp_master`, which don't list it. They don't list `sqlite_master` itself either.

Ask `pragma_table_info` for the names that query doesn't find, as Rails 8.1 did for every table.

## For Thomas

What breaks: SQLite can open a second database file next to the first one. On Rails 8.1 you can use its tables like your own. On Rails main, Rails says the table doesn't exist.

What changes: when Rails doesn't find a table in its new combined query, it asks SQLite directly, as before.

How likely people hit it: rarely, only apps that attach a second SQLite file.
