---
id: SAR1
repo: rails/rails
kind: fix
area: "Active Record, store_accessor on a loaded model"
reviewer: kamipo
branch: store-accessor-keeps-attribute-methods-4
head: "ec7bebaae11b476db0b9607759bcd73147dd7cdb"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 60769
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/sar1]
impact: "Unreleased 8.2 regression since 2026-12-23: calling store_accessor on a loaded model breaks attribute overrides that call super, method(:name) and an app's method_missing on records loaded before. 39 Forem specs fail on it. Main only, no released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "ec7bebaae11b476db0b9607759bcd73147dd7cdb", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: only the 4 sqlite3 command-line dump tests fail, as on main", "bundle exec rubocop on the changed files"], skipped: ["postgresql and Active Model: all tests passed on 28ace142f1, which has the same code apart from one comment, not rerun", "mysql2 and trilogy", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61183
note: "2026-12-30: Thomas saw the diff, asked to drop the code comment and approved opening. ec7bebaae1 drops it and two test lines the regression test did not need. Each remaining test catches a mistake no other test in six related files catches: the first fails on main, the second when the schema reset for accessors is just deleted. 2026-12-29: found by the app-suite round of 2026-12-29 (Forem). A runtime attribute or has_delegated_json call has the same effect since e877f4b3e and 4d2b531e8 and is not covered. Rejected versions: only deleting the reset could store an encrypted value in plaintext; 00200a14d stopped plain Active Model classes from recomputing attributes; 3cba83c60 undefined the methods before recording the declaration, so a concurrent reader could bring back stale ones. Two differences from main remain, both listed in bench/upstream/sar1: a schema cache changed without reset_column_information, and a loaded child with its own attribute of the accessor's name."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #60769","open PRs naming add_pending_accessor_modifications that change activemodel/lib/active_model/attribute_registration.rb, activerecord/lib/active_record/attributes.rb"], hits: []}
passes:
  - {reviewer: neon, orb: TU-035NWAxHj3gexQs3v41e2r, head: "ec7bebaae11b476db0b9607759bcd73147dd7cdb", date: 2026-12-30, verdict: nits, open: "no blockers and no smaller diff; optional third test for normalizes left out, since the encrypts test already fails when the schema reset is dropped; SQLite only, no full suites by the reviewer"}
  - {reviewer: thomas, head: "ec7bebaae11b476db0b9607759bcd73147dd7cdb", date: 2026-12-30, verdict: approve, open: "saw the diff of 28ace142f1, asked to drop the comment and for a leaner diff and exact tests, and approved opening; has not seen this head itself"}
  - {reviewer: astra, orb: TU-035NWB29ELub5O1eKeizqS, head: "ec7bebaae11b476db0b9607759bcd73147dd7cdb", date: 2026-12-30, verdict: nits, open: "no code change asked; the body now tells virtual attributes from columns; SQLite only, no full suites by the reviewer"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "28ace142f18f65e00eda5b402bf39f439d468d16", date: 2026-12-29, verdict: approve, open: "the two remaining differences don't block if disclosed; SQLite only, no full suites by the reviewer"}
  - {reviewer: neon, orb: TU-035NM7WV1QzGAWXmOO68xs, head: "28ace142f18f65e00eda5b402bf39f439d468d16", date: 2026-12-30, verdict: approve, open: "no blockers; a runtime attribute with a default undefines the methods twice, main once, which slightly widens a reader race main already has; SQLite only, no full suites by the reviewer"}
---

# Keep attribute methods when `store_accessor` is called on a loaded model

Since #60769, `store_accessor` registers its keys like attributes. On a model that is already loaded, that undefines the attribute methods, so a record loaded before the call loses them until they are generated again, for example by the next `new`:

```ruby
class Profile < ActiveRecord::Base
  def bio = super&.upcase
end

profile = Profile.create!(bio: "x")
Profile.store_accessor :data, :theme
profile.bio # => NoMethodError: super: no superclass method 'bio', was "X"
```

An app that keeps its accessor names in the database and adds them at runtime runs into this.

A key isn't an attribute, so this undefines the methods only when an attribute is declared. The schema is still reloaded, so the checks for `normalizes` and `encrypts` on a key still run.

Two cases differ from main. If a loaded subclass already has its own attribute or column with the key's name, the subclass's methods win, as on 8.1. If that isn't a column, a `normalizes` on the parent's key then doesn't run there; for a column it still raises. If the schema cache changes without `reset_column_information`, a later `store_accessor` still reloads the columns but no longer regenerates their methods.

## For Thomas

What breaks: Rails gives each model a method per column. On main, adding a store accessor to a model that is already in use deletes those methods, and records loaded earlier can no longer call them until Rails happens to create them again. Forem adds its profile fields this way.

What changes: Adding an accessor leaves the methods alone. The safety checks for encrypted and normalized attributes still run.
