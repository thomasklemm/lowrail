---
id: TRX1
repo: rails/rails
kind: fix
area: "Action Text, Trix form helper"
reviewer:
branch: action-text-input-ids-3
head: "08c635d02a35a7855f6d39653fcfc2e1ea8b3b45"
base: main
built_on: "8fee28d687"
introduced_by: 51238
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/trx1]
impact: "Unreleased 8.2 regression that loses edits: with the edit forms of two records on a page, the second Trix editor shows the first record's content and writes into the first form."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "08c635d02a35a7855f6d39653fcfc2e1ea8b3b45", ran: ["all Action Text template, unit, integration and model tests, Ruby 4.1.0: one failure, EditorPreviewTest, which main has too in this orb", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61251
note: "2026-12-30: opened with Thomas's OK in the place of TX1. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Looked left and right: the rest of 51238 in tag_helper.rb and trix_editor.rb, and Lexxy, whose 8.1 helper builds the same id. SLI1 came from the same look around. Editors other than Trix get an unused input attribute for a record with a field id. 2026-12-31: AdityaPagare619 (no repo role) noted in a review that two forms for new records, or for the same record twice, still share an id. True, and 8.1.4.1 does the same (trix_ids_81.rb); main and this head too (trix_ids_test.rb). Saved records are the regression and are fixed. Lead, not built: unique ids for new records would change ids that 8.1 and the existing form helper tests expect. Answered 2026-12-31 under the standing approval for answers, text approved by Opus (comment 8240780982); a different input: per rich_textarea avoids the clash."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #51238","open PRs naming render, render_in that change actiontext/app/helpers/action_text/tag_helper.rb, actiontext/lib/action_text/editor/trix_editor.rb"], hits: ["references #51238: basecamp/rails#40 (PR, open, jorgemanrubia): Make Lexxy the default Action Text editor for new applications"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "08c635d02a35a7855f6d39653fcfc2e1ea8b3b45", date: 2026-12-30, verdict: approve, open: "a hand-written model with to_key and model_name but no to_model gets the counter; leave as is"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "08c635d02a35a7855f6d39653fcfc2e1ea8b3b45", date: 2026-12-30, verdict: approve, open: "the condition for plain objects is not tested on its own"}
  - {reviewer: thomas, head: "08c635d02a35a7855f6d39653fcfc2e1ea8b3b45", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to go ahead"}
---

# Restore record-specific hidden input ids for Trix

Trix finds its hidden input by id. Since #51238 (unreleased) that id no longer has the id of the record, so two edit forms on a page use the same one:

```erb
<% @comments.each do |comment| %>
  <%= form_with model: comment do |form| %>
    <%= form.rich_textarea :content %>
  <% end %>
<% end %>
```

Every editor then shows the content of the first comment, and what is typed goes into the first form. Forms without a model have the same problem.

Include the record in the id again, and use a counter without a record, as in Rails 8.1.

## For Thomas

What breaks: a page with more than one rich text form, such as a list of comments that can each be edited. The second editor shows the first comment's text. What the user types there is dropped when they save the second form, or saved to the first comment if they save that one.

Why: Rails moved the editor code into a new class, and the record's number got lost from the name that links the editor to its form field.

What changes: the number is back.

How likely people hit it: high for apps with inline editing or a comment form per post. Nobody sees an error. I reproduced it in Chromium with the real Trix editor; I didn't run a public app.
