---
id: GBD1
repo: rails/rails
kind: fix
area: "Action Pack, integration tests"
reviewer:
branch: integration-get-body-3
head: "44107093a4d69ab4032870b1618dd198ef9a3fac"
base: main
built_on: "8fee28d687"
introduced_by: 57140
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/gbd1]
impact: "Fault in an unreleased 8.2 option: get(path, body:) in an integration test puts the body into the URL, though it is documented as always sent as the request body."
rank: 14
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "44107093a4d69ab4032870b1618dd198ef9a3fac", base: "789de24219c651d2d425fbf6b7985708c5047858", ran: ["integration_test.rb merged into the base above, with and without the fix","bundle exec rake test in actionpack, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2027-01-01: queued at the end with Thomas's OK, because the option is documented to send a body. Merged into main 789de24219 its test passes, and fails without the fix. 2026-12-30: held with Thomas's OK: a rare case of a new test option, and 14 lines with private rack-test calls. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Not a regression from 8.1, which has no body: option. Looked left and right: POST, DELETE and HEAD send it correctly; AJC1 is the other fault in 57140. Merges cleanly with AJC1. The upload branch can go if a maintainer wants less code."
ownership: {date: 2027-01-01, checked: ["open PRs cross-referencing #57140","open PRs naming process that change actionpack/lib/action_dispatch/testing/integration.rb"], hits: ["references #57140: rails/rails#61245 (PR, open, thomasklemm): Send `as: :json` test requests without params as JSON again"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "44107093a4d69ab4032870b1618dd198ef9a3fac", date: 2026-12-30, verdict: approve, open: "a multipart content type set by hand without a file is not encoded as multipart"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "44107093a4d69ab4032870b1618dd198ef9a3fac", date: 2026-12-30, verdict: approve, open: "the upload branch is optional; explain send in the PR (the methods are private before rack-test 2.0)"}
  - {reviewer: thomas, head: "44107093a4d69ab4032870b1618dd198ef9a3fac", date: 2027-01-01, verdict: approve, open: "told the coordinator to follow its recommendation to queue it"}
---

# Send `body:` in the body of a GET request in integration tests

#57140 (unreleased) added `body:` to always send params as the request body. For GET requests they still end up in the query string:

```ruby
get "/search", body: { q: "rails" }, as: :json
# requests /search?{"q":"rails"} without a body
```

Rails and rack-test both add `:params` to the URL of a GET request. Pass the body as `:input` instead, encoded as rack-test does for other methods. The encoders are called with `send` because they are private before rack-test 2.0.

## For Thomas

What breaks: only tests, and only with a new option that isn't released yet. `get "/search", body: {...}` should send a request with a body, but puts the data into the address instead.

Why: the test helper hands the data over in a way that the library underneath always turns into an address for GET requests.

What changes: the data is sent as the body, as documented.

How likely people hit it: rare. Few apps accept GET requests with a body; search APIs are the usual case. The reason to fix it is that the option is new and documented to do this.
