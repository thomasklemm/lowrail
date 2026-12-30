---
id: FP5
repo: rails/rails
kind: fix
area: Action Controller flash
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "Only the first redirect sets the shared notice on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 1
state: held
note: "Await selection. No patch."
passes: []
---

# Leave redirect flash options intact

## For Thomas

`OPTIONS = { status: :see_other, notice: "Updated" }` and `redirect_to("/posts", OPTIONS)` twice across requests. Flash deletes the notice. Both statuses stay 303. Check Redirecting's own deletes separately. See the linked options search.
