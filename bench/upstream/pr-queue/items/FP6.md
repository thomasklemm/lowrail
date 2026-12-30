---
id: FP6
repo: rails/rails
kind: fix
area: Action View form_for
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "Two posts get the same form ID on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 2
state: held
note: "Await selection. No patch."
passes: []
---

# Keep form_for defaults local to each form

## For Thomas

`opts = { url: "/posts" }; posts.each { |post| form_for(post, opts) { "" } }` retains the first ID in `opts[:html]`. The same method deletes top-level `:remote`. FP7 covers the separate nested delete. See the linked searches.
