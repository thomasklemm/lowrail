---
id: RLL1
repo: rails/rails
kind: fix
area: "Action View, renderable objects in controllers"
reviewer:
branch: renderable-controller-locals-2
head: "6dd69d54b2e9f30beceb10fd1b734dfbe96d1561"
base: main
built_on: "8fee28d687"
introduced_by: 50623
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/rll1]
impact: "Unreleased 8.2 regression: render(component, locals:) in a controller loses the locals, and the layout gets local variables named template, layout and prefixes that hide helpers of the same name."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "6dd69d54b2e9f30beceb10fd1b734dfbe96d1561", ran: ["bundle exec rake test in actionview and actionpack, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61246
note: "2026-12-30: opened with Thomas's OK. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Looked left and right: the other render paths of 50623 (views, collections, renderable:, Action Text) keep the given locals; RIN1 is the other fault in 50623."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #50623","open PRs naming _normalize_args that change actionview/lib/action_view/rendering.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "6dd69d54b2e9f30beceb10fd1b734dfbe96d1561", date: 2026-12-30, verdict: approve, open: "string keys of OrderedOptions and inherited keys of InheritableOptions are not found; not a regression"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "6dd69d54b2e9f30beceb10fd1b734dfbe96d1561", date: 2026-12-30, verdict: approve, open: "template:, action: and prefixes: given by the caller stay locals"}
  - {reviewer: thomas, head: "6dd69d54b2e9f30beceb10fd1b734dfbe96d1561", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Fix the locals of a renderable object rendered in a controller

Since #50623 (merged in May 2026, not released yet), `render(component)` in a controller uses its options as the locals, including the ones Rails adds. The layout gets local variables such as `template` and `layout`, which hide helpers of the same name, and `locals:` is overwritten:

```ruby
render(component, locals: { title: "Home" })
# `title` is undefined in the layout
```

Keep the given `locals:`. Otherwise use the options that aren't render options, so `render(component, name: "Local")` still works.

## For Thomas

What breaks: a controller that answers with a component and a layout. Values passed to the layout with `locals:` no longer arrive. A helper called `template` or `layout` returns nothing inside the layout.

Why: a new short form, `render(component, name: "x")`, treats all options as values for the component, including Rails' own.

What changes: the values passed with `locals:` arrive again, and Rails' own options stay out. The new short form keeps working.

How likely people hit it: apps that render components directly from controllers and pass a page title or similar to the layout. I know of no public app that fails.
