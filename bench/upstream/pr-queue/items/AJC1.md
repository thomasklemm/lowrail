---
id: AJC1
repo: rails/rails
kind: fix
area: "Action Pack, integration tests"
reviewer:
branch: json-content-type-without-params
head: "fcd85e0db946f6742fd487fe80cde5eb220a8281"
base: main
built_on: "35ddff2427"
introduced_by: 57140
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/ajc1]
impact: "Unreleased 8.2 regression: test requests with as: :json and no params are sent as form data, so APIs that accept only JSON answer 415. 8 of 38 API specs of Hirley/task_keeper_api fail on main; none on 8.1 or with the fix."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "fcd85e0db946f6742fd487fe80cde5eb220a8281", base: "35ddff242799c28c5b5ab4c558c01f232f9f4ba5", ran: ["coordinator, this head: integration_test.rb 113 runs, 0 failures; 1 failure without the lib change", "on 3508749aa1, the same diff: bundle exec rake test in actionpack, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61245
note: "2026-12-30: opened with Thomas's OK. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Looked left and right: the rest of 57140, controller tests, follow_redirect! and the other encoders; GBD1 is the other fault in 57140. If a maintainer doesn't want the content type on GET, (body_params || method != :get) is the fallback."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #57140","open PRs naming process that change actionpack/lib/action_dispatch/testing/integration.rb"], hits: []}
passes:
  - {reviewer: thomas, head: "fcd85e0db946f6742fd487fe80cde5eb220a8281", date: 2027-01-02, verdict: approve, open: "told us to rebase and force-push, to rerun a CI that was red only from the ForkTrackerTest flake"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "fcd85e0db946f6742fd487fe80cde5eb220a8281", date: 2026-12-30, verdict: approve, open: "carried by coordinator from 3508749aa1: rebase without conflicts, range-diff identical; tests rerun with and without the fix on main 35ddff2427"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "fcd85e0db946f6742fd487fe80cde5eb220a8281", date: 2026-12-30, verdict: approve, open: "carried by coordinator from 3508749aa1: rebase without conflicts, range-diff identical; tests rerun with and without the fix on main 35ddff2427"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "3508749aa1cfdc95f6a772563acb46e5c53522f3", date: 2026-12-30, verdict: approve, open: "no blockers in 7,040 requests per tree; a GET with params gets an empty wrapper key from parameter wrapping"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "3508749aa1cfdc95f6a772563acb46e5c53522f3", date: 2026-12-30, verdict: approve, open: "no blockers; the test covers POST, not GET"}
  - {reviewer: thomas, head: "3508749aa1cfdc95f6a772563acb46e5c53522f3", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Send `as: :json` test requests without params as JSON again

Since #57140 (unreleased), integration tests set the content type of `as:` only when the request has a body. Without params, this is sent as `application/x-www-form-urlencoded`:

```ruby
delete "/articles/1", as: :json
```

An API that accepts only JSON rejects that request, so its tests fail. Always set the content type, as before.

`get` with params and `as: :json` stays a GET request with a query string.

## For Thomas

What breaks: tests, not apps in production. A test that sends a JSON request without params now sends form data instead. If the API insists on JSON, it answers "unsupported media type" and the test fails.

Why: a change to the test helpers sets the JSON label only when there is something to send.

What changes: the label is always set, as in Rails 8.1. Controller tests never lost it.

How likely people hit it: any app with a strict JSON API and a test for a delete or a "do this now" request. In one public app, 8 of 38 API tests fail on main and pass with the fix.
