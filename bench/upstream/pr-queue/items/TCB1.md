---
id: TCB1
repo: rails/rails
kind: fix
area: "Action View, tag builder"
reviewer:
branch: tag-builder-content-and-block-5
head: "890904938a4eaa99bcdab1e93830251ea0f4713a"
base: main
built_on: "8fee28d687"
introduced_by: 56293
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/tcb1]
impact: "Unreleased 8.2 regression: tag.p('Hello ') { tag.b('World') } prints the block's HTML as text, and a nil block or Integer content raises TypeError. No app confirmed; 8.1 dropped the content."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "890904938a4eaa99bcdab1e93830251ea0f4713a", ran: ["test/template/tag_helper_test.rb, Ruby 4.1.0: 119 runs, 0 failures; six library mutations each fail it", "bundle exec rake test in actionview on 08cd27cb2a, same library code: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61238
note: "2026-12-30, evening: Thomas wants wrong behaviour fixed even without a known public app, if private apps can plausibly hit it. Recommended to open; test and texts reworked after both reviews. Waits for his OK. 2026-12-30: held for Thomas to decide on opening. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Earlier head b3cbf8012a turned an unsafe SafeBuffer into raw HTML."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56293","open PRs naming tag_string that change actionview/lib/action_view/helpers/tag_helper.rb"], hits: ["names tag_string, changes its file (1 open PRs name it): rails/rails#54042 (PR, open, naofumi): Tag helper buffer for nested elements with multiple children"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "b3cbf8012a", date: 2026-12-30, verdict: changes, open: "an unsafe SafeBuffer returned by the block became raw HTML; reproduced, fixed in cf20b03938"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "b3cbf8012a", date: 2026-12-30, verdict: changes, open: "same finding; also the test passed with content that was never escaped; reproduced, fixed in 96ec30eaa9"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "96ec30eaa9031df167e087fee97a22466ebc4fc2", date: 2026-12-30, verdict: approve, open: "no blockers in 286 combinations; a block that changes the content string itself no longer changes what is rendered; no full suite by the reviewer"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "96ec30eaa9031df167e087fee97a22466ebc4fc2", date: 2026-12-30, verdict: approve, open: "no blockers; PR 54042 also edits tag_string and may conflict; no full suite by the reviewer"}
  - {reviewer: astra, orb: TU-035NlZW4yRTCSChKN9Fm9k, head: "08cd27cb2afc2d9367b7413cbdf75464f53634a6", date: 2026-12-30, verdict: changes, open: "the shortened test let unescaped block HTML through; assertion restored in a readable form"}
  - {reviewer: opus, orb: TU-035NlcTk0vTxSKKVLbryZI, head: "08cd27cb2afc2d9367b7413cbdf75464f53634a6", date: 2026-12-30, verdict: approve, open: "wording, adopted"}
  - {reviewer: astra, orb: TU-035NlZW4yRTCSChKN9Fm9k, head: "890904938a4eaa99bcdab1e93830251ea0f4713a", date: 2026-12-30, verdict: approve, open: "optional: another title; plain before String"}
  - {reviewer: opus, orb: TU-035NlcTk0vTxSKKVLbryZI, head: "890904938a4eaa99bcdab1e93830251ea0f4713a", date: 2026-12-30, verdict: approve, open: "no blockers"}
  - {reviewer: thomas, head: "890904938a4eaa99bcdab1e93830251ea0f4713a", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; asked to open it"}
---

# Don't escape a tag builder's block twice when it also has content

Since #56293 (unreleased), a tag builder renders both its content and its block. When the content is a plain String, the HTML of the block was escaped too:

```ruby
tag.p("Hello ") { tag.b("World") }
# => <p>Hello &lt;b&gt;World&lt;/b&gt;</p>
```

Escape the content on its own, then add the block:

```ruby
# => <p>Hello <b>World</b></p>
```

This also fixes a `TypeError` when the block returns `nil` after String content, or when the content is an Integer.

## For Thomas

What breaks: Rails 8.2 lets you write `tag.p("Hello ") { tag.b("World") }` and shows both parts. If the first part is ordinary text, the second part's tags show up as visible text on the page instead of formatting.

Why: both parts were glued together first, and the result was escaped as one piece of untrusted text.

What changes: only the first part is escaped. HTML that isn't marked safe stays escaped in both parts.

How likely people hit it: Rails 8.1 ignored the first part when there was a block, so old code rarely has both. It hits people who use the new feature with any HTML in the block.
