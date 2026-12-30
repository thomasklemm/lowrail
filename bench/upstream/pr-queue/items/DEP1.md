---
id: DEP1
repo: rails/rails
kind: fix
area: "Action Pack, development error page"
reviewer:
branch: error-page-ascii-templates
head: "99ed85e9b5d5fda2e318d41fb752757e606971b0"
base: main
built_on: "b5516ad574"
introduced_by: 56692
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/error_encoding, bench/upstream/sxe1]
impact: "Unreleased 8.2 regression, development only: the error page for a template error whose message is binary with non-ASCII characters is replaced by the plain 500 page. 8.1 shows it when the template is ASCII. Ordinary code: a helper that raises with a Net::HTTP response body."
rank: 14
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "99ed85e9b5d5fda2e318d41fb752757e606971b0", ran: ["bin/test test/dispatch/debug_exceptions_test.rb, Ruby 4.1.0: 65 runs, 0 failures; 2, 1 and 1 errors with the layout, trace and route template of main", "bundle exec rake test in actionpack on c31417ac3b, which has one more test: 4678 runs, 0 failures", "bundle exec rubocop on the changed Ruby test"], skipped: ["memcached tests", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: 56692 (commit f2fe0f8802) added the triangle as a cosmetic change; its description and discussion don't mention encodings. Small: development only, and the log still has the error. Errors raised in a controller, and pages with a non-ASCII template, fail on 8.1 too and still do. The pencils, shown only with an editor configured, fail the same way in the trace (also on 8.1) and in the routes table (fbe1dac248, not on 8.1); found by an Opus review of a864dfffc6 and added. Each is needed: with only the trace changed, the routing error page still fails. Earlier heads: error-page-ascii-layout, error-page-css-escape, error-page-ascii-characters."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56692"], hits: []}
passes: 
  - {reviewer: opus, orb: TU-035NrgBfTKe0lY9ikgcYmS, head: "99ed85e9b5d5fda2e318d41fb752757e606971b0", date: 2026-12-30, verdict: approve, open: "exact head; only a wording nit"}
  - {reviewer: astra, orb: TU-035NnFQW3BgF0kYkM1oxcP, head: "4e5c476d903d9a14b2ea33cf7b5fedf28b8d1c3a", date: 2026-12-30, verdict: changes, open: "code and test approved; commit message and body overstated the trigger. a864dfffc6 has the same tree with the proposed texts"}
  - {reviewer: astra, orb: TU-035NnFQW3BgF0kYkM1oxcP, head: "a864dfffc640f9adab2ccecdfde5c689d6f8530f", date: 2026-12-30, verdict: approve}
  - {reviewer: astra, orb: TU-035NnFQW3BgF0kYkM1oxcP, head: "c31417ac3b0f4d3d4bd6386823444d4e03ecb6bf", date: 2026-12-30, verdict: changes, open: "code and tests approved; text only: the pencil in the routes table is not on 8.1. Its replacements are in 99ed85e9b5"}
  - {reviewer: opus, orb: TU-035NoRkMGkjVFgJN59jc7n, head: "c31417ac3b0f4d3d4bd6386823444d4e03ecb6bf", date: 2026-12-30, verdict: approve, open: "99ed85e9b5 adopts its nits: names routing errors and drops the redundant test"}
  - {reviewer: astra, orb: TU-035NnFQW3BgF0kYkM1oxcP, head: "99ed85e9b5d5fda2e318d41fb752757e606971b0", date: 2026-12-30, verdict: approve}
  - {reviewer: thomas, head: "99ed85e9b5d5fda2e318d41fb752757e606971b0", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to decide, prioritise and open when a slot frees up"}
---

# Show the error page for template errors with binary messages again

Since #56692 (unreleased), the development error page has a `▶` in its CSS, the only non-ASCII character in the layout. Rendering a template error or routing error with a binary message containing non-ASCII bytes now raises an `Encoding::CompatibilityError`. Rails shows the plain 500 page instead of the error details.

For example, when the response contains an accented character:

```erb
<%= raise "Payment failed: #{Net::HTTP.get(uri)}" %>
```

Write the triangle as a CSS escape. It looks the same and restores the error details for ASCII templates, as in Rails 8.1 without an editor configured.

The `✏️` links to a configured editor cause the same problem in the stack trace and the routes table. The trace links also affect Rails 8.1. Write the pencils as HTML entities.

## For Thomas

What breaks: in development, when a page fails and the error text contains another service's answer with an umlaut or accent, Rails main shows the plain 500 page instead of the error details. Rails 8.1 shows the details for errors in a page, unless the page itself has such characters or an editor is configured.

What changes: the triangle on the error page, and the pencils that open your editor, are written with plain characters. They look the same in the browser.

How likely people hit it: rarely, and only in development. The error is still in the log.
