---
id: CIR1
repo: rails/rails
kind: fix
area: "Action Mailbox, conductor routes"
reviewer: "mattyr (#59950)"
branch: conductor-inbound-email-route-name-3
head: "f21fb1a4349efdc5bab4a66c9dd1aaf134791aa5"
base: main
built_on: "8fee28d687"
introduced_by: 59950
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
impact: "Since #59950 (merged 2026-11-26, unreleased) the conductor routes are prepended in development and test, and the unnamed `post \"inbound_emails\"` takes the path-derived name inbound_emails, so an app's top-level `resources :inbound_emails` loses its name there: inbound_emails_path points at the conductor in development/test and at the app in production. No affected caller found: GitHub code search finds 9 non-copy `resources :inbound_emails` in config/, and the current ones (betagouv/collectif-objets, one-work/rails_com) are namespaced (api_v1_, panel_), so they don't collide. One-token fix (`as: nil`)."
evidence: [bench/upstream/rails_main_hotlines/names82]
rank: 20
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "f21fb1a4349efdc5bab4a66c9dd1aaf134791aa5", ran: ["railties/test/application/routing_test.rb, Ruby 4.1.0: 40 runs, 0 failures", "all Action Mailbox tests on the same library code: 127 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other Railties tests", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61240
note: "2026-12-30, evening: Thomas wants wrong behaviour fixed even without a known public app, if private apps can plausibly hit it. Recommended to open: `resources :inbound_emails` is an ordinary route in an app that receives mail. Waits for his OK. 2026-12-30, evening: HELD again. Thomas doubts the relevance and left the call to us. A new GitHub code search (first 100 of 243 hits, mostly copies of Rails) found no maintained public app that is affected: the only top-level `resources :inbound_emails` are sachinr/impart (Rails 3.2, last push 2014) and richessler/mailgun_poc (Rails 4.2, 2016); no hit for `as: :inbound_emails`; the live apps namespace theirs. Private apps are not visible to the search. Worst case, reproduced: an app route with `as: :inbound_emails` raises ArgumentError in development and test. All other conductor routes keep their names from before 59950, and no other route Rails adds needs a change. `as: nil` because the index route already holds the name for the same path. Open it if an affected app or an issue turns up. 2026-12-30: taken up again. The reasons to hold it, no large reach and the freeze until the 8.2 beta, are gone since our caps were dropped. rails 59950 states that route names stay unchanged. Rebased, the test lost a line it did not need. 2026-11-30 (census 14, docs/upstream/rails-main-census-2026-11-30.md): STAYS HELD. A correctness fix with no affected caller found; the census does not measure it and the compatibility freeze until the 8.2 beta applies. 2026-11-27 (Rails 8.2 name-collision sweep): held as a parked idea, correctness fix with no caller of reach found (DECISIONS: only PRs with large relevance open; compatibility freeze until the 8.2 beta). Repro inbound_emails_route.rb: 8.1.4.1 all envs and main production give GET /inbound_emails -> inbound_emails#index; main development/test give POST /rails/conductor/action_mailbox/inbound_emails; branch matches 8.1.4.1 in all three. New railties routing test fails on main and passes on head; routing_test 40 runs, routes_test 8, actionmailbox 125, all green; RuboCop clean. Not reviewed: open it only if a real app is found or a maintainer touches these routes again, after thermos-sol and Astra on the head."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59950"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NlGmgYsQFw2wQQLGEtc, head: "f21fb1a4349efdc5bab4a66c9dd1aaf134791aa5", date: 2026-12-30, verdict: approve, open: "optional: the test can use the routes helper instead of app_file; wording suggestions"}
  - {reviewer: opus, orb: TU-035Nl62ZqaMv9EbjBcHZF4, head: "f21fb1a4349efdc5bab4a66c9dd1aaf134791aa5", date: 2026-12-30, verdict: approve, open: "optional: say in the commit message that both routes share one path"}
  - {reviewer: thomas, head: "f21fb1a4349efdc5bab4a66c9dd1aaf134791aa5", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; asked to open it"}
---

# Leave the `inbound_emails` route name to the app

Since #59950, the Action Mailbox conductor's create route takes the name `inbound_emails` in development and test, before the app can use it.

- With `resources :inbound_emails`, `inbound_emails_path` returns `/rails/conductor/action_mailbox/inbound_emails` in development and test, but `/inbound_emails` in production.
- With `as: :inbound_emails` on an app route, loading the routes raises `ArgumentError: Invalid route name, already in use: 'inbound_emails'` in development and test.

The index route already uses the name `rails_conductor_inbound_emails` for this path, so pass `as: nil` to leave the create route unnamed, as it was when generated by `resources`.
