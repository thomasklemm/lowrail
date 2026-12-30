---
id: STC1
repo: rails/rails
kind: fix
area: "CI flakiness (Railties tests that start Chrome)"
reviewer: yahonda
branch: railties-system-tests-rack-test
head: "23397f2ad56afdc609d5a2b2280171bcc6138935"
base: main
built_on: "cb533dee3c"
introduced_by: "e6cf57df8a"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "One of the eight tests turned five builds of unrelated pull requests red between 2026-12-15 and 2026-12-23. The other seven depend on the same download but were not seen failing on Buildkite. Tests only."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; no CHANGELOG for test changes"
ci: {head: "23397f2ad56afdc609d5a2b2280171bcc6138935", ran: ["the eight tests on Ruby 4.1.0 with the download blocked: all fail before, all pass after", "test_runner_test.rb in full: 99 runs, 4 failures that main has too in this orb (no sqlite3 command, no MySQL user)", "rubocop on the changed files"], skipped: ["the other Ruby versions of the CI matrix"]}
state: merged
pr: 61202
note: "2026-12-30: found by the second flaky-test survey. Replaces fbef978b64, which changed only the app_host test; Astra's review found the other seven and that the app_host test no longer checked its precedence over the server URL. Reversing the precedence now fails the test."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #36741"], hits: []}
passes:
  - {reviewer: astra, orb: TU-035NdARfzdRcAdnxJz749Y, head: "23397f2ad56afdc609d5a2b2280171bcc6138935", date: 2026-12-30, verdict: approve, open: "reviewed as e2101a241f, same tree; a regression probe fails each of the eight tests; the message now quotes a failed Chrome download instead of a ChromeDriver one"}
  - {reviewer: neon, orb: TU-035NdAW1okATdJSOJI3mOp, head: "23397f2ad56afdc609d5a2b2280171bcc6138935", date: 2026-12-30, verdict: approve, open: "reviewed as e2101a241f, same tree; all eight fail offline before and pass after; library mutations fail each of the eight"}
  - {reviewer: thomas, head: "23397f2ad56afdc609d5a2b2280171bcc6138935", date: 2026-12-30, verdict: approve, open: "told us to follow our recommendation, which was to open it"}
---

# Don't download Chrome in Railties tests

Eight tests of system test cases use Selenium with Chrome. When Chrome isn't installed, Selenium Manager downloads it, and the tests fail when the download does, for example in [this build](https://buildkite.com/rails/rails/builds/140126):

```
Unsuccessful response (429 Too Many Requests) for URL
https://storage.googleapis.com/chrome-for-testing-public/159.0.8154.112/linux64/chrome-linux64.zip
```

They check URL helpers, the test runner and the Active Job adapter, and none of them opens a page, so use `rack_test`.

With `rack_test` the session has no server, so the `Capybara.app_host` test stubs its URL to still check that `app_host` comes first.

## For Thomas

What breaks: Eight Rails tests fetch a whole Chrome browser from Google although none of them opens a page. When Google refuses the download, the build of an unrelated pull request turns red.

What changes: The tests use the built-in driver that needs no browser.
