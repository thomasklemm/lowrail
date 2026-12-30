---
id: DEP1
repo: rails/rails
kind: fix
area: "Action Pack, development error page"
reviewer:
branch: error-page-ascii-layout
head: "4e5c476d903d9a14b2ea33cf7b5fedf28b8d1c3a"
base: main
built_on: "d0b049e313"
introduced_by: 56692
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/error_encoding]
impact: "Unreleased 8.2 regression, development only: the error page for a template error whose message is binary with non-ASCII characters is replaced by the plain 500 page. 8.1 shows it when the template is ASCII. Ordinary code: a helper that raises with a Net::HTTP response body."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "4e5c476d903d9a14b2ea33cf7b5fedf28b8d1c3a", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 4676 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: in-review
note: "2026-12-30: 56692 (commit f2fe0f8802) added the triangle as a cosmetic change; its description and discussion don't mention encodings. Small: development only, and the log still has the error. Errors raised in a controller, and pages with a non-ASCII template, fail on 8.1 too and still do. The other non-ASCII characters in the error pages, the pencils, appear only with an editor configured."
passes: []
---

# Show the error page for template errors with binary messages again

Since #56692 (unreleased), the layout of the development error page has a `▶` in its CSS, the only character there that isn't ASCII. If a template raises an error with a binary message that has non-ASCII characters, rendering the page now raises an `Encoding::CompatibilityError`:

```erb
<%= raise "Payment failed: #{Net::HTTP.get(uri)}" %>
```

Write the triangle as a CSS escape. It looks the same.

## For Thomas

What breaks: in development, when a page fails and the error text contains another service's answer with an umlaut or accent, Rails main shows the plain 500 page instead of the error details. Rails 8.1 shows the details, unless the page itself has such characters.

What changes: the triangle on the error page is written with plain characters, which look the same in the browser.

How likely people hit it: rarely, and only in development. The error is still in the log.
