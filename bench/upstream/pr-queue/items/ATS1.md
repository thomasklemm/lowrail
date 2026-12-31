---
id: ATS1
repo: byroot/activerecord-typedstore
kind: fix
area: "Store attribute methods on Rails 8.2"
reviewer: byroot
branch: g5-attribute-methods-after-reset
head: "89fa7ce96f9ce947f9ac505fa51e52b67d0906ae"
base: master
built_on: "263050a19621d76c140042601f72f31d47cedfba"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ecosystem/patches/g5-typedstore-attribute-methods-after-reset.patch, bench/upstream/ecosystem/typedstore-reset]
impact: "activerecord-typedstore (4.5M downloads) on Rails main: after reset_column_information, the generated store methods such as public? raise NoMethodError. A side effect of our own RCM1 (rails/rails 61271). The released 1.6.0 doesn't work on Rails main at all; the gem's main does, except for this."
rank:
risky: false
contributing: "no CONTRIBUTING, no PR template, no AI policy, no CHANGELOG"
ci: {head: "89fa7ce96f9ce947f9ac505fa51e52b67d0906ae", ran: ["rspec with SQLite, Ruby 4.1.0, four seeds: Rails 8-1-stable 581 examples, no failures; Rails main 1 failure that main has without the patch (a DateTime in a YAML store)"], skipped: ["MySQL and PostgreSQL models", "Rails 6.1 to 8.0: both reviewers read the source instead"]}
state: ready
pr: 116
note: "2026-12-31, ecosystem round 3. Forked and pushed with Thomas's OK; rerun by the coordinator on Rails main 106590f21c with and without the change. The commit is the git am patch in bench/upstream/ecosystem/patches/g5-typedstore-attribute-methods-after-reset.patch. Accepted: while one thread regenerates the methods after a reset, another can briefly miss them. An expire_attribute_methods override was tried and declined: it breaks undefine_attribute_methods."
ownership: {date: 2026-12-31, checked: ["no branch diff (gh api repos/byroot/activerecord-typedstore/compare/master...thomasklemm:g5-attr)"], hits: []}
passes:
  - {reviewer: thomas, head: "89fa7ce96f9ce947f9ac505fa51e52b67d0906ae", date: 2026-12-31, verdict: approve, open: "'Ja zu allen drei: SNV1 und AJK2 öffnen, die drei Gems forken'"}
  - {reviewer: astra, orb: "TU-035OGN2S90dCtjmgmYy4Zh", head: "4a9624e8fa1cffce857fcb4a14d569910e848a7c", date: 2026-12-31, verdict: changes, open: "short window for other threads; its alternative was withdrawn"}
  - {reviewer: opus, orb: "TU-035OGN3ynTljkwtr47UY4a", head: "4a9624e8fa1cffce857fcb4a14d569910e848a7c", date: 2026-12-31, verdict: nits, open: "drop the code comment, adopted"}
  - {reviewer: astra, orb: "TU-035OGN2S90dCtjmgmYy4Zh", head: "89fa7ce96f9ce947f9ac505fa51e52b67d0906ae", date: 2026-12-31, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035OGN3ynTljkwtr47UY4a", head: "89fa7ce96f9ce947f9ac505fa51e52b67d0906ae", date: 2026-12-31, verdict: approve, open: ""}
---

# Define the store's attribute methods again on Rails 8.2

On Rails main, `public?` and the other generated store methods disappear after `reset_column_information`:

```ruby
class Shop < ActiveRecord::Base
  typed_store(:settings) { |s| s.boolean :public, default: false }
end

Shop.new.public? # => false
Shop.reset_column_information
Shop.new.public? # => NoMethodError
```

Rails no longer calls `undefine_attribute_methods` there. It drops the generated methods when it next generates them, since rails/rails#61271, so the gem didn't notice that its own were gone.

This defines them whenever Rails has generated the model's methods. Released Rails versions behave as before.

## For Thomas

What breaks: this gem lets a model keep several settings in one column and adds methods such as `public?` for them. On Rails main those methods disappear when Rails reloads the table's columns, for example in a migration. Our own Rails change RCM1 caused this.

What changes: the gem adds its methods again whenever Rails rebuilds the model's methods.

Why it is safe: on released Rails versions nothing changes.
