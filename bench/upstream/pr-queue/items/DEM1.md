---
id: DEM1
repo: rails/rails
kind: fix
area: "Action Pack, error log"
reviewer:
branch: log-causes-mixed-encodings
head: "d520a4785aa9a5478ca2bdff61de2205761f7804"
base: main
built_on: "d0b049e313"
introduced_by: 
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/error_encoding]
impact: "Old bug, also on 8.1: an exception is not logged at all, in production too, when its message is binary with non-ASCII characters and the template source or another message in the cause chain has non-ASCII characters as well. Ordinary code: raise with a Net::HTTP response body, rescued and re-raised with a message in German or French."
rank: 10
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "d520a4785aa9a5478ca2bdff61de2205761f7804", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 4676 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-30: shown in a booted app on 8.1 and main. The lines are joined as before and converted only when that raises, so nothing that is logged today changes. The first head, a0ed8e6a47, converted every message in ExceptionWrapper; it lost errors that are logged today when a log tag, the template source or a backtrace line had the other encoding. Covers a valid binary or Latin-1 message in a template with non-ASCII source. Not covered: the development error page still fails for such messages, as on 8.1 (DEP1 restores one case); a non-ASCII log tag in another encoding than the message. Recorded, not built: the JSON error page of an API app fails for a message that is not valid UTF-8, where the error is already logged. Same mistake elsewhere, not changed: StreamingTemplateRenderer#log_error, whose file SEL1 changes. Not logged, as on main: messages in UTF-16, and a conflicting message in an encoding without a converter, such as Windows-1258. Neighbours with an own item: TEL1, DEP1, SXE1. The branch error-page-message-encoding holds the earlier heads."
ownership: {date: 2026-12-30, checked: ["open PRs naming log_array, join_lines, to_utf8 that change actionpack/lib/action_dispatch/middleware/debug_exceptions.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NmqfTskUp7GzUphw4DQ, head: "a0ed8e6a47d59b4127ba79ebab9d6ca4a8c63a0e", date: 2026-12-30, verdict: changes, open: "converting before the join loses errors that are logged today; redesigned in 0b1a52fe71"}
  - {reviewer: astra, orb: TU-035NmqfTskUp7GzUphw4DQ, head: "0b1a52fe7174d1a7fc45020d99dda5694bfcc73f", date: 2026-12-30, verdict: approve, open: "wording nits, taken in d520a4785a"}
  - {reviewer: opus, orb: TU-035NnFNuuoUJW8dAgQRazV, head: "0b1a52fe7174d1a7fc45020d99dda5694bfcc73f", date: 2026-12-30, verdict: changes, open: "two inaccurate sentences and to_utf8 reassigning its argument; taken in d520a4785a"}
  - {reviewer: astra, orb: TU-035NmqfTskUp7GzUphw4DQ, head: "d520a4785aa9a5478ca2bdff61de2205761f7804", date: 2026-12-30, verdict: approve}
  - {reviewer: opus, orb: TU-035NnFNuuoUJW8dAgQRazV, head: "d520a4785aa9a5478ca2bdff61de2205761f7804", date: 2026-12-30, verdict: approve, open: "nit: no test covers a character without a UTF-8 equivalent"}
  - {reviewer: thomas, head: "d520a4785aa9a5478ca2bdff61de2205761f7804", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to decide, prioritise and open when a slot frees up"}
---

# Log exceptions whose causes have messages in other encodings

`Net::HTTP` returns binary strings by default. If the response contains "Ungültige Karte", neither of these exceptions is logged:

```ruby
begin
  raise "Payment failed: #{Net::HTTP.get(uri)}"
rescue
  raise "Zahlung für Bestellung fehlgeschlagen"
end
```

`DebugExceptions` joins the messages of an exception and its causes, which raises an `Encoding::CompatibilityError`, so the original error never reaches the log. A message and the template's source can conflict in the same way.

Convert the lines to UTF-8 when they can't be joined. Binary lines are read as UTF-8, and invalid byte sequences are replaced. Everything that could be logged before is logged unchanged.

## For Thomas

What breaks: an app calls another service, gets an error text with an umlaut or accent back, and raises an error with it. If the app's own error text or page also has such a character, the log shows the request but not the error. The visitor sees the normal 500 page.

Why: Rails glues the texts together, and Ruby refuses to join two texts with different encodings.

What changes: when that happens, Rails turns the texts into UTF-8 and joins them then. Characters it can't read become the replacement character �.

How likely people hit it: apps in languages with accents that put a service's answer into an error message. Rails 8.1 has the same bug.
