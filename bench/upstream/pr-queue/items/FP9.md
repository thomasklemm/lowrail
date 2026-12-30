---
id: FP9
repo: rails/rails
kind: fix
area: Action View FormBuilder fields_for
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "Frozen nested field options raise on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 3
state: held
note: "Frozen input only in the probe. No patch."
passes: []
---

# Keep parent builder state out of fields_for options

## For Thomas

`f.fields_for(:comment, { namespace: "main" }.freeze) { |c| c.text_field(:title) }` raises when the builder adds its defaults before dispatching to the template. See FP6–8 and the linked search for other form writes.
