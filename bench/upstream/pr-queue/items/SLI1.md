---
id: SLI1
repo: rails/rails
kind: fix
area: "Action Text, attachment partials"
reviewer:
branch: action-text-in-editor-strict-locals-2
head: "c77ba67184f38f12dd77b9efba8ce80f2b02981a"
base: main
built_on: "8fee28d687"
introduced_by: 58511
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/sli1]
impact: "Unreleased 8.2 regression: an attachment partial with strict locals raises 'unknown local: :in_editor' when its rich text is edited, so the edit page fails."
rank: 3
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "c77ba67184f38f12dd77b9efba8ce80f2b02981a", ran: ["bundle exec ruby on the template, actionpack and activerecord tests of actionview, Ruby 4.1.0: 0 failures", "bundle exec rake test in actionpack: 0 failures", "all Action Text template, unit, integration and model tests: one failure, EditorPreviewTest, which main has too in this orb", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61253
note: "2026-12-30: approved by Thomas, waits for a Rails slot behind RHM1. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Changes Action View too: a partial can now be given implicit locals, as collections already do. Looked left and right: every local that main newly passes to an app's partial or template; in_editor is the only one. in_gallery raises the same way on 8.1 and stays."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #58511","open PRs naming editor_attachment_content, render_partial_template, normalized_formats, render that change actiontext/lib/action_text/attachments/conversion.rb, actionview/lib/action_view/renderer/partial_renderer.rb, actionview/lib/action_view/template.rb"], hits: ["names render, changes its file (103 open PRs name it): rails/rails#58742 (PR, open, akashchamp): Fix #58736: make Action View template compilation Ractor-local","names render, changes its file (103 open PRs name it): rails/rails#45958 (PR, open, jhawthorn): WIP: Add a cache per-request partial lookup cache to lookup context","names render, changes its file (103 open PRs name it): rails/rails#45122 (PR, open, matthewd): ActiveSupport::Inspect: easily set up constrained inspect output"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "c77ba67184f38f12dd77b9efba8ce80f2b02981a", date: 2026-12-30, verdict: approve, open: "implicit_locals is reachable from an app's own render options; no test that in_editor still arrives"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "c77ba67184f38f12dd77b9efba8ce80f2b02981a", date: 2026-12-30, verdict: approve, open: "same two remarks, both optional"}
  - {reviewer: thomas, head: "c77ba67184f38f12dd77b9efba8ce80f2b02981a", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to go ahead"}
---

# Don't require `in_editor` in Action Text partials with strict locals

Since #58511 (unreleased), Action Text passes `in_editor: true` to every partial that renders an attachment in the editor. If the partial has strict locals and doesn't declare it, the form raises:

```erb
<%# locals: (image:, in_gallery: false) -%>
```

```
ActionView::Template::Error: unknown local: :in_editor
```

Pass it as an implicit local, like the counter and iteration of a collection (#49780), so that such partials don't get it.

## For Thomas

What breaks: the edit page of a rich text that contains an attachment such as a mention, if the app's template for it lists the values it accepts. The page raises an error.

Why: Rails now hands such templates one more value, and a template with a fixed list refuses values it doesn't know.

What changes: Rails leaves the value out for templates that don't ask for it.

How likely people hit it: moderate. better-together-org/community-engine-rails has two such editor templates and runs on Rails 8.1, so upgrading would break them; I read its code and didn't run it.
