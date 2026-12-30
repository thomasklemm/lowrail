---
id: CSL1
repo: rails/rails
kind: fix
area: "Action Pack, CSRF warnings"
reviewer:
branch: csrf-warning-controller-setting
head: "9abff1724f0aec31f895be719ed54b3d0f738336"
base: main
built_on: "d0b049e313"
introduced_by: 56355
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/csl1]
impact: "Unreleased 8.2 regression: a controller's own log_warning_on_csrf_failure is ignored. Hits any app that sets it in one controller, such as a webhook endpoint that turns the warnings off. Only logging is affected; requests are still blocked."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "9abff1724f0aec31f895be719ed54b3d0f738336", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 4680 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61269
note: "2026-12-30: 56355 moved the warnings to a log subscriber and 59962 turned the check into a condition on the event. Descriptions, reviews and comments of both read: neither says the setting should become global. Merges cleanly with 61225 (CSR1); the merged tree passes both changed test files. Accepted: with the setting off on ActionController::Base the event is built again when it was skipped since 59962, because only the event knows the controller. Searched for the same mistake: the other settings that log subscribers read from a framework's Base were already read there in 8.1. The tests ran on fe77aff91e, which has the same tree."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56355","open PRs naming csrf_token_fallback, csrf_request_blocked, csrf_javascript_blocked, warn_on_csrf_failure, instrument_csrf_event that change actionpack/lib/action_controller/log_subscriber.rb, actionpack/lib/action_controller/metal/request_forgery_protection.rb, actionpack/lib/action_controller/structured_event_subscriber.rb"], hits: ["references #56355: cookpad/omniauth-rails_csrf_protection#31 (PR, open, ilianah): Define action_name for OmniAuth::RailsCsrfProtection::TokenVerifier","references #56355: cookpad/omniauth-rails_csrf_protection#32 (PR, open, federico-carrocera): Update invalid authenticity token exceptions","references #56355: rails/rails#61225 (PR, open, thomasklemm): Verify CSRF tokens outside controllers again"]}
passes:
  - {reviewer: opus, orb: TU-035NrgBfTKe0lY9ikgcYmS, head: "9abff1724f0aec31f895be719ed54b3d0f738336", date: 2026-12-30, verdict: approve, open: "exact head; only a wording nit in the commit message"}
  - {reviewer: thomas, head: "9abff1724f0aec31f895be719ed54b3d0f738336", date: 2026-12-30, verdict: approve, open: "approved for opening as Rails slots free up; relayed by the coordinator"}
  - {reviewer: astra, orb: TU-035NmqZt99kYhSnFHHFgCT, head: "9abff1724f0aec31f895be719ed54b3d0f738336", date: 2026-12-30, verdict: approve, open: "same tree and parent as fe77aff91e; new sentences checked against its runs"}
  - {reviewer: opus, orb: TU-035NmzHNmp1tjJwbHHQtjP, head: "fe77aff91eac73acd93fd80d4eee98d426dc6406", date: 2026-12-30, verdict: approve, open: "started by the coordinator; the new head 9abff1724f changes only the commit message"}
  - {reviewer: astra, orb: TU-035NmqZt99kYhSnFHHFgCT, head: "fe77aff91eac73acd93fd80d4eee98d426dc6406", date: 2026-12-30, verdict: nits, open: "no blockers; main and fix accept the same requests in 320 cases. Declined: a notification published by other code without the setting is no longer logged, no such publisher known; the test sets the instance, not the class"}
---

# Respect a controller's own `log_warning_on_csrf_failure`

`log_warning_on_csrf_failure` can be set per controller. Since #56355 (unreleased), only the setting of `ActionController::Base` counts:

```ruby
class WebhooksController < ApplicationController
  self.log_warning_on_csrf_failure = false # still logs the warnings
end
```

A controller that turns the warnings on gets none when `ActionController::Base` has them off.

The warnings are now logged by a log subscriber, which doesn't know the controller's setting. Pass it along with the event.

## For Thomas

What breaks: an app can switch off the "Can't verify CSRF token" warning for one controller, for example one that other services call. On Rails main the switch does nothing, so the log fills up again. The other direction fails too: the warning can't be switched on for one controller.

What changes: the controller's own setting counts again, as in Rails 8.1. Which requests are blocked doesn't change.

How likely people hit it: apps where a controller's setting differs from the one on `ActionController::Base`. That includes API controllers that add forgery protection, because they have their own default. Setting it once for ordinary controllers works.
