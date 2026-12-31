---
id: AHH1
repo: active-hash/active_hash
kind: fix
area: "Polymorphic belongs_to and where with ActiveHash records"
reviewer:
branch: polymorphic-rails-8-2
head: "ba13076d189f4fb4e1d16f8908356e81135e3bed"
base: master
built_on: "22276e54b6"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ecosystem/patches/g2-active-hash-polymorphic-belongs-to.patch]
impact: "active_hash (21.5M downloads) on Rails main: assigning an ActiveHash record to a polymorphic belongs_to, or passing one to where, raises NoMethodError: schema_context."
rank:
risky: false
contributing: "no CONTRIBUTING, no PR template. No AI policy. CHANGELOG is written per release."
ci: {head: "ba13076d189f4fb4e1d16f8908356e81135e3bed", ran: ["rake spec, Ruby 4.1.0, Rails 8-1-stable: no failures", "rake spec on Rails main: 3 failures that main has without the patch; two change frozen _reflections in the test, one is the reused connection pool of rails/rails 59028"], skipped: ["the other Ruby and Rails versions of the CI matrix"]}
state: held
pr:
note: "2026-12-31, ecosystem round 3. Not pushed: thomasklemm has no fork of the gem. The commit is the git am patch in bench/upstream/ecosystem/patches/g2-active-hash-polymorphic-belongs-to.patch."
ownership: {date: 2026-12-31, checked: ["no branch diff (gh api repos/active-hash/active_hash/compare/master...thomasklemm:polymorphic-ra)"], hits: []}
passes:
  - {reviewer: astra, orb: "TU-035OErPIHzaXDxSDGhqfcu", head: "ba13076d189f4fb4e1d16f8908356e81135e3bed", date: 2026-12-31, verdict: nits, open: "text only: asks to drop the example block, kept because our bodies carry one example"}
  - {reviewer: opus, orb: "TU-035OErQrfnLcm5pog551Ah", head: "ba13076d189f4fb4e1d16f8908356e81135e3bed", date: 2026-12-31, verdict: nits, open: "text only, same point"}
---

# Support assigning and querying ActiveHash records on Rails 8.2

On Rails main, assigning an ActiveHash record to a polymorphic `belongs_to` raises:

```
NoMethodError: undefined method 'schema_context' for class Country
```

`School.where(city: city)` with `belongs_to_active_hash :city` raises the same error.

Active Record now asks the record's class for `schema_context`, `current_schema_context`, `primary_key_definition` and `resolve_alias` to find the keys of an association. This adds the four methods next to `polymorphic_name` and `composite_primary_key?`, which exist for the same reason. Released Rails versions don't call them.

The existing polymorphic spec fails on Rails main without this change. A new spec covers `where`, which works with these associations since Rails 8.1.
