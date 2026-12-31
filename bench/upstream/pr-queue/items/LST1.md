---
id: LST1
repo: shadabahmed/logstasher
kind: fix
area: "Log subscribers on Rails 8.2"
reviewer:
branch: g4-structured-event-log-subscribers
head: "69291a7d00e742a67b16a00e1eac389dfca896d8"
base: main
built_on: "0fdc1b9"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ecosystem/patches/g4-logstasher-rails-8-2.patch]
impact: "logstasher (7.5M downloads) on Rails main: an app with config.logstasher.enabled = true doesn't boot, because Rails' log subscribers no longer have attach_to. Reproduced with a minimal app; 8.1 boots."
rank:
risky: false
contributing: "no CONTRIBUTING, no PR template. No AI policy. CHANGELOG is written per release."
ci: {head: "69291a7d00e742a67b16a00e1eac389dfca896d8", ran: ["rspec, Ruby 4.1.0, Rails 8-1-stable and main, with the suite's setup shims: 116 examples, no failures on either"], skipped: ["Rails 7.0 and 8.0 with Ruby 3.0 to 3.3 from the CI matrix; both reviewers read the 7.x source instead"]}
state: held
pr:
note: "2026-12-31, ecosystem round 3. Not pushed: thomasklemm has no fork of the gem. The commit is the git am patch in bench/upstream/ecosystem/patches/g4-logstasher-rails-8-2.patch. The gem's last commit is from 2025-11 and PRs from 2026 are unanswered. record_enabled is left out: it already fails since Rails 7.2, and on main it also stops the boot."
ownership: {date: 2026-12-31, checked: ["no branch diff (gh api repos/shadabahmed/logstasher/compare/main...thomasklemm:g4-structured-eve)"], hits: []}
passes:
  - {reviewer: astra, orb: "TU-035OFJjKePobnSm3OjW8xX", head: "6c7f961b34f3823b701fec3b65c0da7bc299322e", date: 2026-12-31, verdict: changes, open: "log levels lost, application subclasses removed, parameter list hard-coded; all fixed"}
  - {reviewer: opus, orb: "TU-035OFJlGMGl50c3IwRAHtD", head: "6c7f961b34f3823b701fec3b65c0da7bc299322e", date: 2026-12-31, verdict: changes, open: "log levels lost, scheduled jobs untested; fixed"}
  - {reviewer: astra, orb: "TU-035OFJjKePobnSm3OjW8xX", head: "c438c19cd9a7be86aec999c4072f2c7a92bb5284", date: 2026-12-31, verdict: changes, open: "NameError for a Metal-only controller, fixed"}
  - {reviewer: opus, orb: "TU-035OFJlGMGl50c3IwRAHtD", head: "c438c19cd9a7be86aec999c4072f2c7a92bb5284", date: 2026-12-31, verdict: approve, open: "text nit, adopted"}
  - {reviewer: astra, orb: "TU-035OFJjKePobnSm3OjW8xX", head: "69291a7d00e742a67b16a00e1eac389dfca896d8", date: 2026-12-31, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035OFJlGMGl50c3IwRAHtD", head: "69291a7d00e742a67b16a00e1eac389dfca896d8", date: 2026-12-31, verdict: approve, open: ""}
---

# Attach to notifications on Rails 8.2

An app with logstasher enabled doesn't boot on Rails main:

```
NoMethodError: undefined method 'attach_to' for class LogStasher::ActionView::LogSubscriber
```

Rails' own log subscribers now read structured events (rails/rails#55900), so their subclasses can't be attached to notifications any more. Rails still sends the notifications.

On Rails 8.2, the view and job subscribers now inherit from `ActiveSupport::LogSubscriber`, with the log levels they had. `suppress_app_log` also removes Rails' loaded subscribers from the event reporter. Released versions keep the current parent classes.

For a page view and a job, 8.1 and main write the same logstash lines at the warn, info and debug levels.

`record_enabled` is not covered: it already fails since Rails 7.2, which removed `runtime`.
