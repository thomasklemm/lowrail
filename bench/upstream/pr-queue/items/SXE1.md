---
id: SXE1
repo: rails/rails
kind: fix
area: "Active Support, syntax errors"
reviewer:
branch: syntax-error-invalid-message
head: "c68d6dcd272034862cd82f94059a35e7b5d8e3ae"
base: main
built_on: "b5516ad574"
introduced_by: 
tracker: []
depends_on: [SXR1]
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/sxe1]
impact: "Old bug, also on 8.1, with Ruby 3.4 and 4.0 (tried 3.4.13, 4.0.7, 4.0.10): a syntax error next to text that isn't UTF-8, such as an old Latin-1 comment, is neither shown nor logged when the file is loaded during a request. Ruby 3.4 also cuts a character in half when it shortens a long line, so a valid UTF-8 file can trigger it there (cut_probe.rb). Mostly development, where files are loaded on demand."
rank: 13
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "c68d6dcd272034862cd82f94059a35e7b5d8e3ae", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 4677 runs, 0 failures", "bundle exec rake test in activesupport: 7289 runs, 0 failures, the same as main b5516ad574 without the change", "the two new tests with the lib of main: both fail", "bundle exec rubocop on the changed files"], skipped: ["memcached and redis tests", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: suggested by the coordinator as a neighbour of DEM1; shown in a booted app (pages.rb). Ruby 4.1.0's default parser leaves out the quote when the source is invalid, so it is not affected; its older parser is, for method names and symbols. The HTML page also failed in simple_format with the HTML 4 sanitizer (load_defaults before 7.1), found by an Opus review of b14c0dd356; the proxy's message is now scrubbed. With reloading on, the page and log need SXR1 as well: without it they show the ArgumentError that SXR1 describes. The same review reported a syntax error wrapped in Template::Error failing in line_number; rendering never makes one, because Template#render rescues StandardError only. SyntaxErrorInTemplate does have the proxy as its cause; the scrubbed trace covers it. Found in review, not covered, same on 8.1: a file that declares another encoding (# encoding: iso-8859-1) gives a valid Latin-1 message, which is logged but still breaks the page; converting the message to UTF-8 would cover it but raises for encodings Ruby cannot convert. Also not covered: a template that is itself not valid in its encoding fails in other code. Earlier heads: syntax-error-message-encoding, syntax-error-invalid-bytes, syntax-error-scrubbed-message."
ownership: {date: 2026-12-30, checked: ["open PRs naming message, parse_message_for_trace that change activesupport/lib/active_support/syntax_error_proxy.rb"], hits: []}
passes: 
  - {reviewer: astra, orb: TU-035NnFXFATmyg5OdsZzcd7, head: "b7db70016e1963dcb9927e970d419039caaa1ded", date: 2026-12-30, verdict: changes, open: "the eval branch of the same method still raised, and the example did not reproduce; both fixed in b14c0dd356"}
  - {reviewer: astra, orb: TU-035NnFXFATmyg5OdsZzcd7, head: "b14c0dd35621c21f8afd99cc70765851b9fed334", date: 2026-12-30, verdict: approve}
  - {reviewer: opus, orb: TU-035NoReGjH2XsfWsFAHkKi, head: "e1498059cfc576b6d663d9e1fbefe3327452e3ee", date: 2026-12-30, verdict: changes, open: "the example only shows the syntax error together with SXR1; now depends on it. A file with a declared encoding is recorded, not covered"}
  - {reviewer: astra, orb: TU-035NnFXFATmyg5OdsZzcd7, head: "e1498059cfc576b6d663d9e1fbefe3327452e3ee", date: 2026-12-30, verdict: changes, open: "a subclass that overrides message lost its location; fixed with its replacement in c68d6dcd27"}
  - {reviewer: astra, orb: TU-035NnFXFATmyg5OdsZzcd7, head: "c68d6dcd272034862cd82f94059a35e7b5d8e3ae", date: 2026-12-30, verdict: approve}
  - {reviewer: opus, orb: TU-035NoReGjH2XsfWsFAHkKi, head: "c68d6dcd272034862cd82f94059a35e7b5d8e3ae", date: 2026-12-30, verdict: approve}
  - {reviewer: thomas, head: "c68d6dcd272034862cd82f94059a35e7b5d8e3ae", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to decide, prioritise and open when a slot frees up"}
---

# Show syntax errors whose message contains invalid bytes

On Rails main with Ruby 3.4 or 4.0, referencing `City` during a development request after writing this file gives the public 500 page, and the log doesn't mention the syntax error:

```ruby
File.binwrite("app/models/city.rb", "class City\n  # M\xFCnchen\n  def name(\nend\n")
```

Ruby includes the Latin-1 comment in its UTF-8 error message. `ActiveSupport::SyntaxErrorProxy` raises an `ArgumentError` when it looks for locations in that message, and the HTML page can fail when it formats it.

Scrub the message in the proxy, so Rails can show and log the syntax error.

## For Thomas

What breaks: a developer makes a typo in an old file that has an umlaut saved in an old encoding. Instead of showing the typo, Rails shows its plain error page and logs nothing about it.

Why: Ruby puts a piece of the file into the error text, and Rails trips over the broken character in it.

What changes: Rails replaces the broken character while it reads the error text.

How likely people hit it: rarely, with old files on Ruby 3.4 or 4.0, or with long lines of Japanese or accented text on Ruby 3.4. Rails 8.1 has the same bug.
