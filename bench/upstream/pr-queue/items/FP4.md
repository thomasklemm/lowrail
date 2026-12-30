---
id: FP4
repo: rails/rails
kind: fix
area: Action View time_tag
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "The second date in a list loses its format on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 1
state: held
note: "Await selection. No patch."
passes: []
---

# Preserve time_tag format options

## For Thomas

`opts = { format: "%Y" }; 2.times { time_tag(Date.new(2024, 5, 2), opts) }` changes the label from 2024 to May 02, 2024. Like the earlier asset helper fixes, this consumes the caller's options. See FP5–9 for other writes and the linked searches.
