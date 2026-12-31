---
id: DCA1
repo: rails/rails
kind: fix
area: "Active Record, dup"
reviewer:
branch: dup-after-added-column
head: "9849e439bc6a7554b22f2bebb4171231dfab2994"
base: main
built_on: "903bb50d2a"
introduced_by: 59141
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression since 2026-11-11: dup of a persisted or destroyed record raises KeyError when the model gained an attribute after the record was loaded. 8.1 returns a copy with nil for it. Ordinary code: a migration or a spec that loads records, adds a column, calls reset_column_information and copies them. No public app confirmed to hit it."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "9849e439bc6a7554b22f2bebb4171231dfab2994", ran: ["bundle exec rake test:sqlite3_mem in activerecord, Ruby 4.1.0: 11372 runs, 0 failures, 4 errors because this machine has no sqlite3 command", "hot_compatibility_test.rb with the lib of main: both new tests fail", "bundle exec rubocop on the changed files"], skipped: ["PostgreSQL and MySQL", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-31: four versions. Letting the lazy set add a slot (0f81b66d55) made a copy read an alias after ignored_columns changed. Relaying the copy out without defining the methods (0789916489) made it read a neighbouring column after a migration that removes one column and adds another. Relaying out on any other layout object (5500c6e4ad) changed copies that work on main after a column was only removed. The final condition is the reviewer's: only when the layout the record was loaded with lacks one of the model's attributes. Checking names on every dup cost 15 to 19 percent, so an identity check comes first; dup of an ordinary record then costs the same as on main (55 objects, 35 to 37 us with 15 columns). Copies keep removed and aliased columns, as on main; 8.1 drops them. Not fixed: dup of an unsaved record in the same situation, and the record itself, which has no methods for the new column until another record is instantiated (58469)."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #59141","open PRs naming init_attributes that change activerecord/lib/active_record/attribute_methods/dirty.rb"], hits: ["references #59141: ruby/ruby#19434 (PR, open, tenderlove): ZJIT: Inline Array#fetch"]}
passes:
  - {reviewer: thomas, head: "9849e439bc6a7554b22f2bebb4171231dfab2994", date: 2026-12-31, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator ran the new tests with and without the fix on current main"}
  - {reviewer: astra, orb: TU-035ODAFGH7S9MG7adMjdPK, head: "0f81b66d55d57e52d93e8ecba71eaf0516a0f21e", date: 2026-12-31, verdict: changes, open: "a copy can read another column after ignored_columns changes"}
  - {reviewer: opus, orb: TU-035ODAJMJLWpdPWY9NrBjH, head: "0f81b66d55d57e52d93e8ecba71eaf0516a0f21e", date: 2026-12-31, verdict: approve, open: "withdrawn later: it missed the slot problem"}
  - {reviewer: astra, orb: TU-035ODAFGH7S9MG7adMjdPK, head: "0789916489c6cb7dc1423aff30e5a81ad479f5d4", date: 2026-12-31, verdict: changes, open: "the methods of the old layout read the new one"}
  - {reviewer: opus, orb: TU-035ODAJMJLWpdPWY9NrBjH, head: "0789916489c6cb7dc1423aff30e5a81ad479f5d4", date: 2026-12-31, verdict: changes, open: "same finding; also slots that moved"}
  - {reviewer: astra, orb: TU-035ODAFGH7S9MG7adMjdPK, head: "5500c6e4ad4c73980b28155d3a3e7440f615ec88", date: 2026-12-31, verdict: changes, open: "removing a column alone changes copies that work on main"}
  - {reviewer: opus, orb: TU-035ODAJMJLWpdPWY9NrBjH, head: "5500c6e4ad4c73980b28155d3a3e7440f615ec88", date: 2026-12-31, verdict: changes, open: "ignored_columns without a reset makes the copy read another column"}
  - {reviewer: astra, orb: TU-035ODAFGH7S9MG7adMjdPK, head: "9849e439bc6a7554b22f2bebb4171231dfab2994", date: 2026-12-31, verdict: approve}
  - {reviewer: opus, orb: TU-035ODAJMJLWpdPWY9NrBjH, head: "9849e439bc6a7554b22f2bebb4171231dfab2994", date: 2026-12-31, verdict: approve, open: "no blockers; old-format Marshal dumps and swapping ignored_columns twice without a reset stay as recorded in the README"}
---

# Fix `dup` of a record loaded before a column was added

```ruby
user = User.first
add_column :users, :role, :string
User.reset_column_information
user.dup # => KeyError: key not found: "role"
```

For a record that was saved, `dup` assigns every attribute of the model to the copy. Since #59141, attributes are stored by slot, and the copy still has the layout of the loaded row, without the new column.

Give the copy the model's current layout, and define the attribute methods for that layout, as for any new record. This worked in Rails 8.1, which also left the new attribute without a value.

A column that was selected while it was in `ignored_columns` is now also read correctly in the copy. Its reader returned `nil`.

## For Thomas

What breaks: code loads a user, adds a column to the users table, tells Rails to re-read the columns, then copies that user. The copy fails with an error about the new column.

Why: since November, Rails keeps a record's values in a fixed list of slots. The old record has no slot for the new column.

What changes: the copy gets the slots of the current table. Normal copies cost the same as before.

How likely people hit it: in migrations and tests that keep a record while adding a column. Most code loads its records afterwards and is fine.
