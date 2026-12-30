---
id: SEL1
repo: rails/rails
kind: fix
area: "Action View, streaming"
reviewer:
branch: log-streaming-errors
head: "d05976bb35e2ea733192261e443d0a4798a614ac"
base: main
built_on: "8fee28d687"
introduced_by: 56625
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/sel1]
impact: "Unreleased 8.2 regression: an error in a template rendered with stream: true is no longer logged. 8.1 logs it. Hits any app that streams and has no Rails.error subscriber."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "d05976bb35e2ea733192261e443d0a4798a614ac", ran: ["bundle exec rake test in actionview and actionpack, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61242
note: "2026-12-30, checked by the coordinator: recommended to open as it is, waits for Thomas. The objection of Astra also holds for 8.1. 2026-12-30: held for Thomas to decide on opening. Astra and Opus disagree: Astra wants the log message built so that it can't raise, which 8.1 doesn't do either. Reviewed by Astra and Opus only, because the Gemini allowance is used up."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56625","open PRs naming log_error that change actionview/lib/action_view/renderer/streaming_template_renderer.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "d05976bb35e2ea733192261e443d0a4798a614ac", date: 2026-12-30, verdict: changes, open: "an invalid UTF-8 message, a nil backtrace or a subscriber that freezes the error makes the logging raise and cuts off the redirect; 8.1 raises for the first two as well, so kept"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "d05976bb35e2ea733192261e443d0a4798a614ac", date: 2026-12-30, verdict: approve, open: "no blockers; raise the narrowed rescue separately"}
  - {reviewer: thomas, head: "d05976bb35e2ea733192261e443d0a4798a614ac", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation, and that astra still wants the log message guarded; asked to open it"}
---

# Log errors in streamed templates again

Since #56625 (unreleased), an error in a template rendered with `stream: true` is reported to `Rails.error`, and logged only when there is no error reporter. There always is one, but by default it has no subscribers, so the error leaves no trace.

Report and log it.

## For Thomas

What breaks: when a streamed page fails, the visitor is sent to the error page, but the log says nothing. An app without an error tracker can't find out what went wrong.

Why: Rails now hands the error to its error reporter and skips the log. Nobody listens to that reporter unless the app sets it up.

What changes: the error goes to both. Rails 8.1 logged it, and errors in ordinary pages are still logged.

How likely people hit it: only apps that use `render stream: true`, but there every template error.

Open point: Astra also wants the log message made safe against broken error texts. Rails 8.1 has the same weakness, so I left it out to keep the fix small.
