---
id: CER1
repo: rails/rails
kind: fix
area: "Action View, collection partials"
reviewer:
branch: collection-partial-return-value
head: "525f7f7c84ba20cd1dd72de9ba0811f50212f1cc"
base: main
built_on: "f9c05d0874"
introduced_by: 59118
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c7f5-4543-72f8-980f-591217d2d3cf
evidence: [bench/upstream/siblings_rest_1230]
impact: "Unreleased 8.2 regression: a partial that stops with `return` after some markup leaves that markup in the page when it is rendered for a collection. `return render(...)` loses the content, and a spacer template that returns raises."
rank: 3
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a bug that no release has"
ci: {head: "525f7f7c84ba20cd1dd72de9ba0811f50212f1cc", ran: ["bundle exec rake test in actionview, actionpack and actionmailer, Ruby 4.1.0: 0 failures", "bundle exec rake test in actiontext: 1 failure and 1 error, the same on main (rollup and yarn are missing in the orb)", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61270
note: "2026-12-30: 59118 and its follow-ups 59155 and 59158 say the output is unchanged and never mention an early return. Two earlier forms were withdrawn: replacing bytes in the shared buffer repeated earlier items under better_html with filename annotations, and to_s broke the attributes of returned arrays of tags. Looked left and right: the per-item path (cached, layout, other handlers) and single partials keep the returned value; the streaming layout ignores it on 8.1 too. Small partials, 20 items: about 95 us and 122 objects, main 86 and 120, 8.1 108 and 254; 200 items: 14% slower than main, still faster than 8.1. A table row with 6 links: 3 to 4% slower than main. Accepted: return content_for(...) gives each item its value at that moment, and a collection whose each rescues errors from its own block keeps the failed item, as on main. A public caller, read and not run: _supplementary_document.html.erb in postcode/senoia."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59118","open PRs naming render_collection, collection_into_buffer, render that change actionview/lib/action_view/renderer/collection_renderer.rb, actionview/lib/action_view/template.rb"], hits: ["names render, changes its file (104 open PRs name it): rails/rails#61032 (PR, open, yorzi): Don't share locals between the partials of a collection","names render, changes its file (104 open PRs name it): rails/rails#52515 (PR, open, cmaruz): Render Partial Collection with a layout parameter","names render, changes its file (104 open PRs name it): rails/rails#61253 (PR, open, thomasklemm): Don't require `in_editor` in Action Text partials with strict locals","names render, changes its file (104 open PRs name it): rails/rails#50852 (PR, open, seanpdoyle): Action View: Fallback to existing partial when possible","names render, changes its file (104 open PRs name it): rails/rails#58742 (PR, open, akashchamp): Fix #58736: make Action View template compilation Ractor-local","names render, changes its file (104 open PRs name it): rails/rails#45958 (PR, open, jhawthorn): WIP: Add a cache per-request partial lookup cache to lookup context","names render, changes its file (104 open PRs name it): rails/rails#45122 (PR, open, matthewd): ActiveSupport::Inspect: easily set up constrained inspect output"]}
passes:
  - {reviewer: astra, orb: TU-035Nq6hbVm92GMEEkMXvX9, head: "2a6068b618e7b9fad866d28c0c9c6416824bb515", date: 2026-12-30, verdict: changes, open: "better_html with annotations repeats earlier items; encodings"}
  - {reviewer: astra, orb: TU-035Nq6hbVm92GMEEkMXvX9, head: "58b3794959fa4b6e5a56d1986b284d31c0d09e3f", date: 2026-12-30, verdict: changes, open: "a returned array of tags is printed as Ruby's array representation"}
  - {reviewer: opus, orb: TU-035Nq6jY5ybbdxcwznL6w3, head: "58b3794959fa4b6e5a56d1986b284d31c0d09e3f", date: 2026-12-30, verdict: nits, open: "comment and a test for the withdrawn form, both adopted"}
  - {reviewer: astra, orb: TU-035Nq6hbVm92GMEEkMXvX9, head: "64a68371f4135741868fd8347e06398a8f2c1400", date: 2026-12-30, verdict: approve, open: "no findings"}
  - {reviewer: opus, orb: TU-035Nq6jY5ybbdxcwznL6w3, head: "64a68371f4135741868fd8347e06398a8f2c1400", date: 2026-12-30, verdict: nits, open: "replacement test, adopted"}
  - {reviewer: astra, orb: TU-035Nq6hbVm92GMEEkMXvX9, head: "525f7f7c84ba20cd1dd72de9ba0811f50212f1cc", date: 2026-12-30, verdict: approve, open: "carried over from 64a68371f4: only the replacement test from the Opus review was adopted, word for word"}
  - {reviewer: opus, orb: TU-035Nq6jY5ybbdxcwznL6w3, head: "525f7f7c84ba20cd1dd72de9ba0811f50212f1cc", date: 2026-12-30, verdict: approve, open: "carried over from 64a68371f4: only its own replacement test was adopted, word for word"}
  - {reviewer: thomas, head: "525f7f7c84ba20cd1dd72de9ba0811f50212f1cc", date: 2026-12-30, verdict: approve, open: "standing approval for reviewed Rails bug fixes; the coordinator compared 8.1, main and the fix and ran the tests with and without it"}
---

# Drop an item's output when its partial returns early

A partial can stop with `return`:

```erb
<%# messages/_message.html.erb %>
<li>
  <% return if message.hidden? %>
  <%= message.body %>
</li>
```

`render @messages` used to output nothing for a hidden message, like `render @message` does. Since #59118 (unreleased), the items of a collection share one buffer, so the `<li>` written before the `return` stays in the page. With `return render(...)`, the returned content is lost.

Render the items into a second buffer, which is cleared after each one, and append what the partial returned to the collection's output. A spacer template with a bare `return` now renders nothing instead of raising a `NoMethodError`.

## For Thomas

What breaks: a list is rendered with one partial per entry, and the partial stops early for some entries, for example hidden ones. On Rails main the part written before the stop stays in the page, such as an opened but never closed `<li>`. In Rails 8.1 nothing is shown for that entry.

What changes: a skipped entry leaves nothing behind again. If the partial returns other content instead, that content is shown again.

How likely people hit it: rarely. Most partials that stop early do so on their first line, and those work. We found one public app with the pattern.
