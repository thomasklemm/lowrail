---
id: CSR1
repo: rails/rails
kind: fix
area: "Action Pack, RequestForgeryProtection outside controllers"
reviewer: byroot
branch: csrf-event-outside-controllers
head: "462438e22f140a60da8bdd7650430f87e80e5a27"
base: main
built_on: "645b605970cd1c82ef694d548aed116098531fb1"
introduced_by: 56355
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/csr1]
impact: "Unreleased 8.2 regression since 2025-12-12: with omniauth-rails_csrf_protection 2.0.1 a sign-in with a valid token fails when Sec-Fetch-Site is missing or none and the 8.2 defaults aren't loaded. Seven apps of the app-suite round lock the gem. No released Rails version."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "462438e22f140a60da8bdd7650430f87e80e5a27", ran: ["all Action Pack tests (bundle exec rake test), Ruby 4.1.0: 4676 runs, no failures", "bundle exec rubocop on the changed files"], skipped: ["the other Ruby versions of the CI matrix"]}
state: held
pr:
note: "2026-12-30: built at the coordinator's request; Thomas decides whether to open it. The gem's open pull request 31 defines action_name in the gem instead; its author wrote that the module is expected to be used in controllers. rails/rails 59715 (byroot, merged) says there is no reason to break the gem. rails/rails 56350, merged the same day as 56355, broke it first, through logger."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56355","open PRs naming csrf_token_fallback, instrument_csrf_event that change actionpack/lib/action_controller/log_subscriber.rb, actionpack/lib/action_controller/metal/request_forgery_protection.rb"], hits: ["references #56355: cookpad/omniauth-rails_csrf_protection#31 (PR, open, ilianah): Define action_name for OmniAuth::RailsCsrfProtection::TokenVerifier","references #56355: cookpad/omniauth-rails_csrf_protection#32 (PR, open, federico-carrocera): Update invalid authenticity token exceptions"]}
passes: []
---

# Verify CSRF tokens outside controllers again

On main, signing in through omniauth-rails_csrf_protection fails with a `NameError`, even with a valid token, if the browser sends no `Sec-Fetch-Site` header or sends `none`:

```
undefined local variable or method 'action_name' for an instance of OmniAuth::RailsCsrfProtection::TokenVerifier
```

The gem includes `RequestForgeryProtection` in a class that isn't a controller, which #59715 kept working because there is "no reason to break that". Before Rails checks the token, it now sends an event with the action's name (#56355), and that class has none. Apps that load the 8.2 defaults don't check tokens, so they aren't affected.

This sends the event with a nil action in that case, and the log line names only the class. Events and log lines of controllers stay the same, and a wrong token is still rejected.

## For Thomas

What breaks: in apps that use this gem for sign-in with Google, GitHub and the like, people with older browsers, or on a site without HTTPS, can't sign in after the upgrade to 8.2, and tests of the sign-in fail. It stops once the app turns on the 8.2 defaults.

What changes: Rails no longer asks for the name of the action when there is none. The check of the token itself is untouched.
