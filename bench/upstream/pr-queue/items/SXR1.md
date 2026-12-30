---
id: SXR1
repo: rails/rails
kind: fix
area: "Action Pack, syntax errors"
reviewer:
branch: report-syntax-errors
head: "c5a6b9f18e88ae5098e6d921c0d0bfe98bd65edb"
merged_head: "f65f4b1cf0c9c4d175558a770c4e979416668c86"
base: main
built_on: "b5516ad574"
introduced_by: 54330
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/sxe1]
impact: "Regression in 8.1.0, still on main. Development with reloading: a syntax error in a model, controller or other Ruby file loaded during a request shows and logs as ArgumentError (Reported error must be an Exception), with the syntax error only as its cause. Integration tests raise the ArgumentError too. Templates are not affected. Production, only for files not loaded at boot: the request raises out of the app instead of getting the 500 page, and Rails.error subscribers get an ArgumentError without the syntax error."
rank: 1
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "c5a6b9f18e88ae5098e6d921c0d0bfe98bd65edb", ran: ["bundle exec rake test in actionpack on 3803bd6002, which has the same tree, Ruby 4.1.0: 4677 runs, 0 failures", "executor_test.rb with the lib of main: both new tests fail", "bundle exec rubocop on the changed files"], skipped: ["memcached tests", "railties and the other frameworks", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61259
note: "2026-12-30: found while checking SXE1 in a booted app. Three changes met: e91271a639 (2024-12-17) made the executor report unwrapped_exception, ae5145793a (2025-01-22, 54330) made the reporter reject what is not an Exception, and 9ea2930c26 (54455) made the executor rescue Exception, which adds the development case. linyiru opened the same fix as 59653 on 2026-11-05 and closed it on 2026-11-27 without a comment or a review; it describes production only, not that development is affected. Decided: open ours and name 59653 in the body. Ours also unwraps a proxy that is the cause of a wrapper exception; SyntaxErrorInTemplate has one, and matters once an app adds it to wrapper_exceptions. rescue_response? still reads the proxy class name, so rescue_responses for SyntaxError sets the status but not that check; 59653 changed that too."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #54330","open PRs naming unwrapped_exception that change actionpack/lib/action_dispatch/middleware/exception_wrapper.rb"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NoRQOGwLp6A5BIFJiIX, head: "3803bd6002d614cb7a6e7dabf7a6f9d795c9bc8a", date: 2026-12-30, verdict: changes, open: "code and tests approved; the commit message said every syntax error. Fixed in c5a6b9f18e, same tree, with the wording of the Opus review"}
  - {reviewer: opus, orb: TU-035NoRUqiyV9sUCn08tNyi, head: "3803bd6002d614cb7a6e7dabf7a6f9d795c9bc8a", date: 2026-12-30, verdict: approve, open: "code approved; its text replacements are in c5a6b9f18e word for word"}
  - {reviewer: astra, orb: TU-035NoRQOGwLp6A5BIFJiIX, head: "c5a6b9f18e88ae5098e6d921c0d0bfe98bd65edb", date: 2026-12-30, verdict: approve}
  - {reviewer: thomas, head: "c5a6b9f18e88ae5098e6d921c0d0bfe98bd65edb", date: 2026-12-30, verdict: approve, open: "saw what breaks, the commit link and the recommendation; told us to decide, prioritise and open when a slot frees up"}
---

# Report syntax errors as the error that was raised

Since Rails 8.1, a syntax error in a Ruby file loaded during a request is hidden behind another error. Integration tests raise that error, and in development with reloading, the error page and the log show:

```
ArgumentError (Reported error must be an Exception, got: #<SyntaxError: ...>)
```

In production, this `ArgumentError` leaves the app instead of the 500 page, and error subscribers don't receive the `SyntaxError`.

`ExceptionWrapper#unwrapped_exception` returns the `SyntaxErrorProxy` used by the error pages, and `ActionDispatch::Executor` passes it to the error reporter, which only accepts exceptions since #54330. #59653 by linyiru proposed the same fix and was closed without a review. Return the original `SyntaxError` instead. The development error pages still use the proxy; a custom `exceptions_app` now gets the `SyntaxError` in `action_dispatch.exception`.

## For Thomas

What breaks: a developer makes a typo in a model and reloads the page. Rails should show the typo. Since 8.1 it shows "Reported error must be an Exception", with the typo further down.

Why: Rails puts syntax errors in a wrapper to show them nicely. It then hands the wrapper to its error reporting, which refuses anything that isn't a real error.

What changes: error reporting gets the real error.

How likely people hit it: every Rails 8.1 developer who saves a Ruby file with a syntax error and loads a page that uses it. In production it is rare, because files are loaded at boot.

Someone else, linyiru, opened the same fix in November (#59653) and closed it himself without saying why.
