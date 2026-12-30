---
id: CSR1
repo: rails/rails
kind: fix
area: "Action Pack, RequestForgeryProtection outside controllers"
reviewer: byroot
branch: csrf-event-outside-controllers-2
head: "ac0f7149953e7803fa5ccb51672506c8c514f814"
merged_head: "474c9d4987cb428e1e7488c84780f60927f62716"
base: main
built_on: "645b605970cd1c82ef694d548aed116098531fb1"
introduced_by: 56355
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/csr1]
impact: "Unreleased 8.2 regression since 2025-12-12: with omniauth-rails_csrf_protection 2.0.1 a sign-in with a valid token fails when Rails falls back to the token, because Sec-Fetch-Site is missing or none. The fallback is the default without the 8.2 defaults. Seven apps of the app-suite round lock the gem. No released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "ac0f7149953e7803fa5ccb51672506c8c514f814", ran: ["all Action Pack tests (bundle exec rake test), Ruby 4.1.0: 4676 runs, no failures", "bundle exec rubocop on the changed files"], skipped: ["the other Ruby versions of the CI matrix"]}
state: merged
pr: 61225
note: "2026-12-30: built at the coordinator's request; Thomas decides whether to open it. The gem's open pull requests 31 and 32 define action_name in the gem instead; the author of 31 wrote that the module is expected to be used in controllers. rails/rails 59715 (byroot, merged) says there is no reason to break the gem. rails/rails 56350, merged the same day as 56355, broke it first, through logger."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56355","open PRs naming csrf_token_fallback, instrument_csrf_event that change actionpack/lib/action_controller/log_subscriber.rb, actionpack/lib/action_controller/metal/request_forgery_protection.rb"], hits: ["references #56355: cookpad/omniauth-rails_csrf_protection#31 (PR, open, ilianah): Define action_name for OmniAuth::RailsCsrfProtection::TokenVerifier","references #56355: cookpad/omniauth-rails_csrf_protection#32 (PR, open, federico-carrocera): Update invalid authenticity token exceptions"]}
passes:
  - {reviewer: thomas, head: "ac0f7149953e7803fa5ccb51672506c8c514f814", date: 2026-12-30, verdict: approve, open: "saw the cause, the commit link, the gem's open PRs and the recommendation; asked to open it"}
  - {reviewer: neon, orb: TU-035NiEZNCeZ1DAoWxsBP5i, head: "ac0f7149953e7803fa5ccb51672506c8c514f814", date: 2026-12-30, verdict: approve, open: "no findings, on the final text"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "ac0f7149953e7803fa5ccb51672506c8c514f814", date: 2026-12-30, verdict: nits, open: "no code blockers; library identical to 462438e22f; neither declined change is a must-fix. Its three replacements in the body and For Thomas adopted word for word"}
  - {reviewer: neon, orb: TU-035NiEZNCeZ1DAoWxsBP5i, head: "462438e22f140a60da8bdd7650430f87e80e5a27", date: 2026-12-30, verdict: nits, open: "no blockers; 52 more cases on the gem's verifier, cookie store and trusted origins included. The sentence for Thomas about the 8.2 defaults was already cut. Declined: asserting the event's payload in the new test"}
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "462438e22f140a60da8bdd7650430f87e80e5a27", date: 2026-12-30, verdict: changes, open: "no wrong acceptance found, 576 cases rerun plus cookie store, trusted origins and per-form paths. Taken: the test has its own empty config; the claims about the 8.2 defaults and HTTPS are cut. Declined: is_a?(AbstractController::Base) for a controller that undefines action_name and answers it from method_missing without respond_to_missing?"}
---

# Verify CSRF tokens outside controllers again

On main, a sign-in through omniauth-rails_csrf_protection fails with a `NameError`, even with a valid token, when Rails falls back to the token because `Sec-Fetch-Site` is missing or `none`:

```
undefined local variable or method 'action_name' for an instance of OmniAuth::RailsCsrfProtection::TokenVerifier
```

The gem includes `RequestForgeryProtection` in a class that isn't a controller. #59715 restored support for including the module outside controllers. Before Rails checks the token, it now sends an event with the action's name (#56355), and that class has none.

This sends the event with a nil action in that case, and the log line names only the class. For controllers with a defined action name, the event and log line are unchanged. The fallback still rejects invalid tokens.

## For Thomas

What breaks: in an app that uses this gem to sign in through another service, such as Google, the sign-in can fail when the browser doesn't say where a request comes from and Rails checks the token instead. The fallback is on by default with the 8.1 settings.

What changes: Rails no longer asks for the name of the action when there is none, so it gets to check the token. The check itself is untouched.
