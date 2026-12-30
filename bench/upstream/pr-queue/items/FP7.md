---
id: FP7
repo: rails/rails
kind: fix
area: Action View form_with
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "Only the first form gets data-remote on main and 8-1-stable with local forms by default."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, docs/upstream/forgotten-places-1230.md]
rank: 3
state: held
note: "No separate PR. FP6 needs this same read for symbol and string records, which pass the HTML hash through unchanged."
passes: []
---

# Preserve HTML options passed to form_with

## For Thomas

`html = { remote: true }; 2.times { form_with(url: "/posts", html: html) { "" } }` consumes `:remote` from the nested hash. FP6 covers this in `html_options_for_form_with`. See the linked searches.
