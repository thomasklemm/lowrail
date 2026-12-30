---
id: SXE1
repo: rails/rails
kind: fix
area: "Active Support, syntax errors"
reviewer:
branch: syntax-error-message-encoding
head: "b7db70016e1963dcb9927e970d419039caaa1ded"
base: main
built_on: "d0b049e313"
introduced_by: 
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/sxe1]
impact: "Old bug, also on 8.1, with every Ruby 4.0 release tried (4.0.7, 4.0.9, 4.0.10): a syntax error next to text that isn't UTF-8, such as an old Latin-1 comment, is neither shown nor logged when the file is loaded during a request. Mostly development, where files are loaded on demand."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "b7db70016e1963dcb9927e970d419039caaa1ded", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 4676 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: in-review
note: "2026-12-30: suggested by the coordinator as a neighbour of DEM1, to fix only if a real syntax error can cause it; shown in a booted app on Ruby 4.0.10. Ruby 4.1.0's default parser no longer quotes the source, so it is not affected; its older parser is, for method names and symbols. The Active Support suite was not run; no test there covers this class."
passes: []
---

# Read syntax errors whose message has invalid bytes

On Ruby 4.0, a syntax error next to a comment that isn't UTF-8 gives a plain 500 page in development, and the log doesn't mention the syntax error:

```ruby
class City
  # M\xFCnchen, saved as Latin-1
  def name(
end
```

Ruby 4.0 quotes the source around the error in the message, so the message has invalid bytes. `ActiveSupport::SyntaxErrorProxy` splits it into lines, which raises an `ArgumentError` that hides the syntax error.

Scrub the message before splitting it.

## For Thomas

What breaks: a developer makes a typo in an old file that has an umlaut saved in an old encoding. Instead of showing the typo, Rails shows its plain error page and logs nothing about it.

Why: Ruby puts a piece of the file into the error text, and Rails trips over the broken character in it.

What changes: Rails replaces the broken character while it reads the error text.

How likely people hit it: rarely, with old files and Ruby 4.0. Rails 8.1 has the same bug.
