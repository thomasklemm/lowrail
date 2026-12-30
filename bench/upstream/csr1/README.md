# CSR1: the CSRF token fallback outside a controller

Rails main 645b605970, 8-1-stable db792e9640, fix ac0f714995 (fork branch `csrf-event-outside-controllers-2`), 2026-12-30.
Found by OpenProject in the [app-suite round](../../../docs/upstream/app-suites-2026-12-29.md).

**Cause:** f5a1915f1d (rails/rails 56350) logged the token fallback through `logger`; daa6fae399 (56355) replaced that with an
event that carries `action_name`. omniauth-rails_csrf_protection 2.0.1 includes `RequestForgeryProtection` in a plain class
that has neither, so the check raises before it reads the token.
Repro: [csrf_token_outside_controller.rb](../app_suites/csrf_token_outside_controller.rb).

**Fix:** `instrument_csrf_event` sends `action_name` only if it is defined, private methods included, and nil otherwise. The
log subscriber leaves out the `#` when the action is nil. The structured event keeps the `action` key with nil.

**Other controller-only methods on the path.** `verified_request?` also calls `request`, `params`, `session` and the settings
on `config`; the gem defines these, on 8.1 too. `action_name` was the only one missing. The methods that need more of a
controller (`response`, `content_type`, `handle_unverified_request`) are not called from `verified_request?`.

**Accepted difference:** a controller that undefines `action_name` and answers it from `method_missing`, without
`respond_to_missing?`, now sends nil instead of its name. A controller whose `action_name` returns nil loses the `#` in the
log line.

## Results

Run on 462438e22f, whose library code is the same.

[probe.rb](probe.rb), Ruby 4.0.10 ([runs](runs)): four controllers and five plain classes, with public, private, overridden,
nil and `method_missing` versions of `action_name` and anonymous classes; two strategies; missing, `none`, `same-origin`,
`cross-site` and unknown header values; masked, unmasked, wrong, malformed and missing tokens; the origin check and per-form
tokens. Of 576 requests, main and the fix differ in 60:

* 40 raise `NameError` on main, all in the gem's class or an anonymous subclass. With the fix the 18 with a valid token pass
  and the 22 without a valid one are rejected.
* 20 are a class whose `action_name` returns nil. Only the log line changes, from `VerifierWithName#` to `VerifierWithName`.

All controller requests have the same verdict, event and log line. With the token strategy, verdicts differ from 8.1 only
where main decides by the header on purpose: `same-origin` passes without a token and `cross-site` is rejected with one.

| | 8-1-stable | main | fix |
| --- | --- | --- | --- |
| The gem's own suite at v2.0.1 (5 tests) | 0 failures | 4 | 2 |
| OpenProject's request-phase spec (4 examples), at the round's pin 71e53a6a1e | not rerun | 1 | 0 |
| All Action Pack tests | | | 4,676 runs, 0 failures |

The gem's two remaining failures are not CSR1: the tests expect the text `ActionController::InvalidAuthenticityToken`, and
main renamed that class to `InvalidCrossOriginRequest`, with the old name deprecated (CHANGELOG). The requests are rejected. The
gem's open pull request 32 updates them.
The gem's suite ran with its `test_helper.rb` changed to load Rails from a path.

Without the library change, the new test raises the `NameError` and the extended log subscriber test fails.
