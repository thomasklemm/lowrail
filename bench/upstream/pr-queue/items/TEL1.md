---
id: TEL1
repo: rails/rails
kind: fix
area: "Action View, template errors"
reviewer:
branch: template-error-line-encoding
head: "8e5d6965edae4987799d325ce4ed0afead34ef8f"
base: main
built_on: "d0b049e313"
introduced_by: 
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/error_encoding]
impact: "Old bug, also on 8.1: an error in a template whose message has invalid bytes is not logged at all, in production too, and development shows the plain 500 page. Ordinary code: a template that parses or reports Latin-1 data read as UTF-8, such as an old CSV file or a JSON response."
rank: 6
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "8e5d6965edae4987799d325ce4ed0afead34ef8f", ran: ["bundle exec rake test in actionview, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: shown in a booted app on 8.1 and main. Independent of DEM1, which fixes the case where line_number works and joining the messages fails. Not covered: a non-ASCII template file name together with a binary message; it fails today too. Accepted: a message of a String subclass with its own scrub or =~ is searched differently. The full Action View suite ran on 7133e206fe; the current head changes only the new test, whose file passes."
ownership: {date: 2026-12-30, checked: ["open PRs naming line_number that change actionview/lib/action_view/template/error.rb"], hits: ["names line_number, changes its file (1 open PRs name it): rails/rails#59647 (PR, open, IslamElsayed): Stop reporting ERB syntax errors past the end of the template"]}
passes:
  - {reviewer: thomas, head: "8e5d6965edae4987799d325ce4ed0afead34ef8f", date: 2026-12-30, verdict: approve, open: "approved for opening as Rails slots free up; relayed by the coordinator"}
  - {reviewer: opus, orb: TU-035Nn2yolWbYXlWHrhKcmv, head: "8e5d6965edae4987799d325ce4ed0afead34ef8f", date: 2026-12-30, verdict: approve, open: "started by the coordinator"}
  - {reviewer: astra, orb: TU-035NmqcSijFP1YqtO7PaJ7, head: "8e5d6965edae4987799d325ce4ed0afead34ef8f", date: 2026-12-30, verdict: approve, open: "withdrew its must-fix under the guard rule: no real caller found for a String subclass with an incompatible scrub or =~"}
  - {reviewer: astra, orb: TU-035NmqcSijFP1YqtO7PaJ7, head: "7133e206febb156518f4dc0e000d960971fc271b", date: 2026-12-30, verdict: changes, open: "a String subclass whose scrub needs an argument loses its error; test and body simplified in the next head"}
---

# Find a template error's line when its message has invalid encoding

When the message of an error in a template has invalid bytes, the error is not logged. In development, Rails shows the plain 500 page instead of the error details. For example, with a Latin-1 file read as UTF-8:

```erb
<%= raise "Unknown country: #{File.read("country.txt")}" %>
```

`ActionView::Template::Error#line_number` searches the message for the template's name, which raises `ArgumentError: invalid byte sequence in UTF-8`. This error then hides the original one.

Scrub the message for the search. The message itself is unchanged.

## For Thomas

What breaks: when a page fails and the error text contains broken characters, the log shows nothing about the error. The visitor gets the normal 500 page, but nobody can find out why.

Why: Rails looks for the line number in the error text and trips over the broken characters.

What changes: Rails ignores the broken characters while it looks for the line number.

How likely people hit it: apps that work with old files or services that don't use UTF-8. Rails 8.1 has the same bug.
