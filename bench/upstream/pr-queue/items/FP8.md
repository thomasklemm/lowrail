---
id: FP8
repo: rails/rails
kind: fix
area: Action View FormBuilder button
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "A delete button raises with frozen options on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 3
state: held
note: "Frozen input only in the probe. No patch."
passes: []
---

# Leave button method options unchanged

## For Thomas

`f.button("Remove", { formmethod: :delete }.freeze)` raises at `merge!`. The symbol-name overload already constructs a new hash. See the linked search for nearby open work on argument disambiguation.
