---
id: AAA1
repo: chaadow/active_record-acts_as
fork: thomasklemm/active_record-acts_as
kind: fix
area: Rails main compatibility
reviewer: chaadow
thread: T-01a2d33a-efe8-76fe-97d2-95f4c5c3f9a1
branch: rails-main-associations-and-where
head: "2156a675cfee622a2c3930356b0afa813582799f"
base: master
built_on: "975b4768ae"
introduced_by:
tracker: [chaadow/active_record-acts_as#61]
ownership: {date: 2027-01-02, checked: ["no branch diff (gh api repos/chaadow/active_record-acts_as/compare/master...thomasklemm:rails-ma)","chaadow/active_record-acts_as#61 and what references it"], hits: ["tracker: chaadow/active_record-acts_as#61 (open): Rails main: gem fails to load, and `where` skips the `where!` override"]}
depends_on: []
stacked_on:
alternative_of:
impact: "the gem loads on Rails main again, and where, find_by, exists? and limited eager loads on an acts_as model work there as on 8.1"
evidence: [bench/upstream/acts_as_rails_main]
rank: 3
risky: false
contributing: "README: run rspec, add specs for a new feature. No CONTRIBUTING, no PR template, no rule about AI. CHANGELOG (Keep a Changelog) has an Unreleased section, entry added with the author's handle as in earlier entries"
ci: {head: "2156a675cfee622a2c3930356b0afa813582799f", ran: ["coordinator, this head, Ruby 4.1.0: bundle exec rspec on Rails main 35ddff2427 and on 8.1, 98 examples, 1 failure each (actable_spec.rb:50). Base has the same failure on 8.1 and does not load on main","the same patch as 5b799c0a6d: bundle exec rspec on Ruby 2.7 (Rails 6.0, 6.1, 7.0), 3.2 (6.0 to 7.2), 3.3 (8.0, main) and 4.1 (8.1, main), own gemfiles: green except actable_spec.rb:50 on Ruby 3.3 and later, which fails on base too"], skipped: ["bundle exec rake with the repository's gemfiles: they don't install on Ruby 2.7 today", "Ruby 3.0 and 3.1: not installed"]}
state: ready
pr: 62
note: "Thomas approved the fork and the PR on 2027-01-02. The patch is also in bench/upstream/acts_as_rails_main/fix.patch."
passes:
  - {reviewer: thomas, head: "2156a675cfee622a2c3930356b0afa813582799f", date: 2027-01-02, verdict: approve, open: "approved forking and opening in chat"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "2156a675cfee622a2c3930356b0afa813582799f", date: 2027-01-01, verdict: approve, open: "carried by coordinator from 5b799c0a6d: same parent, diff and message, applied with git am"}
  - {reviewer: astra, orb: "TU-035P3GAVfZZWe8REeKDLhb", head: "2156a675cfee622a2c3930356b0afa813582799f", date: 2027-01-01, verdict: approve, open: "second reviewer; carried by coordinator from 5b799c0a6d: same parent, diff and message, applied with git am"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "b0aaf4d46f", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra; reflect_on_association hides the supermodel's associations, a frozen hash breaks polymorphic preloads on main, custom stringify_keys is bypassed. All three reproduced and fixed in 8bd8638082"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "8bd8638082", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra; an empty list for a condition on several columns raises on released Rails. Reproduced, its replacement adopted verbatim in 419180dd2a"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "419180dd2a", date: 2027-01-01, verdict: approve, open: "GPT-6.3 Astra; head and text, 108 mixed conditions per released pair equal to base"}
  - {reviewer: astra, orb: "TU-035P3GAVfZZWe8REeKDLhb", head: "419180dd2a", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra, second reviewer in place of Gemini 4 Neon, which could not run; a several-column key stops routing of the other keys on main. Reproduced and fixed. Declined: foreign _where! on a released Rails"}
  - {reviewer: astra, orb: "TU-035P3GAVfZZWe8REeKDLhb", head: "7da1b78842", date: 2027-01-01, verdict: approve, open: "GPT-6.3 Astra, second reviewer; withdraws the declined point"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "7da1b78842", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra; Hash subclasses lose their stringify_keys next to a several-column key on main. Reproduced and fixed in b7f3c0c58b. Declined: defaults of new for contradictory conditions"}
  - {reviewer: astra, orb: "TU-035P3GAVfZZWe8REeKDLhb", head: "b7f3c0c58b", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra, second reviewer; on main extract! builds a new instance of a Hash subclass, whose defaults replace the caller's conditions, and dup drops singleton methods. Both reproduced and fixed in 5b799c0a6d"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "b7f3c0c58b", date: 2027-01-01, verdict: changes, open: "GPT-6.3 Astra; the same extract! mistake. Its replacement adopted in 5b799c0a6d"}
  - {reviewer: astra, orb: "TU-035P3GAVfZZWe8REeKDLhb", head: "5b799c0a6d", date: 2027-01-01, verdict: nits, open: "GPT-6.3 Astra, second reviewer; approves. Its wording of the body adopted. Left open: several columns under the string table name still raise on main, as on 8.1"}
  - {reviewer: astra, orb: "TU-035P2eP0jr3bLIQyzTEjd5", head: "5b799c0a6d", date: 2027-01-01, verdict: nits, open: "GPT-6.3 Astra; approves, 12 pairs. Left open: a Hash subclass with a one-argument initialize_clone raises on main. Read the body before the one-sentence wording change"}
---

# Support Rails main

On Rails main, models that call `acts_as` or `actable` fail to load. `belongs_to` and `has_one` no longer return the reflections there (rails/rails#59462), which raises `undefined method 'stringify_keys' for an instance of Array`. The reflection is now looked up by name.

`where` also calls `_where!` instead of `where!` (rails/rails#59634), so `Pen.where(name: "Pilot").to_a` would raise `no such column: pens.name` on SQLite. The override now goes on `_where!` if Rails has it. Released versions keep overriding `where!`.

On main, limited eager loads use array keys and polymorphic preloads pass frozen hashes. The override keeps Rails' eager-load keys intact, routes ordinary keys as before and copies the hash before modifying it. On released versions, the only change to query handling is that frozen condition hashes no longer raise `FrozenError`.

Fixes #61
