---
id: RIN1
repo: rails/rails
kind: fix
area: "Action View, renderable objects"
reviewer:
branch: render-in-without-locals
head: "85b085bf1b790e756b4e6f36c029f6345f7c3df9"
base: main
built_on: "8fee28d687"
introduced_by: 50623
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/rin1]
impact: "Unreleased 8.2 regression: render(component) raises when render_in forwards its arguments to another render_in. With the New Relic agent every ViewComponent rendered on its own fails; also any decorator around a component."
rank: 1
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "85b085bf1b790e756b4e6f36c029f6345f7c3df9", ran: ["bundle exec rake test in actionview, Ruby 4.1.0: 0 failures", "bundle exec rake test in actionview and actionpack with RLL1 merged: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61364
note: "2026-12-30: Thomas told us to open it. Waits for a free slot, because GitHub allows 15 open Rails PRs per author. Reviewed by Astra and Opus only, because the Gemini allowance is used up. No longer waits for RLL1 (2027-01-01): Astra ran both orders, they merge cleanly and pass together. Until RLL1 merges, a component rendered directly by a controller still gets locals, as on main. Rechecked on main 1b3b4d07d9. First in the order, because it is also the largest cost rise of 8.2: with YJIT at log level info a component with a one-argument render_in takes about 12 us on main, 1.0 us with this, 0.08 us on 8.1. Looked left and right: every rescue of ArgumentError and arity check in the frameworks, and every caller of render_in (Action Text forwards its arguments or accepts locals); RLL1 is the other fault in 50623."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #50623","open PRs naming render, render_in that change actionview/lib/action_view/template/renderable.rb, guides/source/layouts_and_rendering.md"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "85b085bf1b790e756b4e6f36c029f6345f7c3df9", date: 2026-12-30, verdict: approve, open: "a wrapper around a one-argument render_in still raises when it is given locals"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "85b085bf1b790e756b4e6f36c029f6345f7c3df9", date: 2026-12-30, verdict: approve, open: "no test covers the check for empty options"}
  - {reviewer: thomas, head: "85b085bf1b790e756b4e6f36c029f6345f7c3df9", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Pass `locals:` to `render_in` only when there are locals

Since #50623 (merged in May 2026, not released yet), `render(component)` calls `render_in` with `locals:`. If that raises an `ArgumentError` and `render_in` takes one argument, it is called again without. That check doesn't see through a `render_in` that forwards its arguments:

```ruby
render(SimpleDelegator.new(component))
# ArgumentError: wrong number of arguments (given 2, expected 1)
```

The New Relic agent wraps `render_in` of ViewComponent like that, so every component rendered on its own fails.

For components that take only the view context, such as phlex-rails 2.4.0 instances, Rails also raises and rescues an `ArgumentError` on every render before retrying.

Without locals there is nothing to pass, so call `render_in` with the view context only, as before. A `render_in` that reads `locals:` needs a default for it, so give the guide's example one.

## For Thomas

What breaks: pages that render a component object, when something sits between Rails and the component. The best known case is the New Relic monitoring agent together with ViewComponent: every single component raises an error.

Why: Rails now hands extra data to components. It has a fallback for components that don't accept it, but the fallback looks only at the outermost object.

What changes: Rails hands over the extra data only when there is some.

How likely people hit it: high for apps with ViewComponent and New Relic, both widely used. Reproduced with view_component 4.25.0 and newrelic_rpm 10.10.0. Apps with their own decorators around components hit it too.

Open RLL1 first or together: it fixes the same thing for components rendered directly by a controller.
