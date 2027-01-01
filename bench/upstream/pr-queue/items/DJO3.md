---
id: DJO3
repo: rails/rails
kind: fix
area: "Active Record, disable_joins"
reviewer:
branch:
head:
base: main
built_on:
introduced_by: de6b4efa3e
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "Released behaviour, 8.1 too: on a scope of a disable_joins association through an ordered association, ids returns the ids of the through records, and pluck ignores the order."
rank: 5
risky: false
state: superseded
note: "2027-01-01: superseded by rails/rails 61346 (kamipo, merged), which orders ids and pluck. 2026-12-31: not built as its own change yet. A reader named ids holds the through ids and hides Relation#ids. Removing it alone returns the right ids in database order, which loses an order that is right today when the last link is a belongs_to: there the through ids are the target ids. So ids needs the order too, and that comes with pluck. djo3-pluck-order.patch orders pluck in Ruby as long as only where was added to the association; other scopes keep the wrong order. Take it up after DJO2."
passes: []
---

# Return the right ids from `ids` on ordered `disable_joins` associations

Not ready. See the note.

## For Thomas

What breaks: on such an association, `author.comments.where(...).ids` returns ids of posts, not of comments. `pluck` returns the right values in the wrong order.

Why it waits: the obvious one-line fix loses the order in a case that is right today, so both have to be solved together.
