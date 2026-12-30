# SEL1: errors in streamed templates are no longer logged

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix d05976bb35 (fork branch `log-streaming-errors`), 2026-12-30, Ruby 4.1.0.

**What breaks:** with `render stream: true`, an error in the template or layout leaves no trace in the log. The visitor is sent to `/500.html`,
the response has status 200, and the only record goes to `Rails.error`, which has no subscriber by default.

**Ordinary code that hits it:** any action with `render stream: true` in an app without an error tracker that subscribes to `Rails.error`.

**8.1 and neighbours:** 8.1 logs the error with its source line and backtrace. On main, the same error in a template that isn't streamed is
still logged.

**Cause:** rails/rails 56625 (21ecb9906f) logs only when there is no error reporter, but `ActiveSupport.error_reporter` is always set. The test
set it to `nil`, so it passed.

**Fix:** report and log. The test no longer removes the reporter.

**Reviews:** Opus approves. Astra asks for changes: building the log message can itself raise, for an invalid UTF-8 message or an error without a
backtrace, and then the redirect to `/500.html` is cut off. 8.1 has the same fault, so the fix keeps it. Main doesn't, because it logs nothing.
Neon is out: Gemini allowance used up.

**Separate difference, not fixed:** 56625 also narrowed `rescue Exception` to `rescue => error`. A `NotImplementedError` in a streamed template now
cuts the response off and is neither logged nor reported; 8.1 logged it and redirected.

[stream.rb](stream.rb) and its [outputs](runs), without and with an error subscriber. The full Action View and Action Pack suites pass.

## The reviewers' disagreement, checked again

[invalid_encoding.rb](invalid_encoding.rb) renders six failing templates with `stream: true`. When the error message has invalid UTF-8, or binary
or Latin-1 bytes next to a template with umlauts, building the log message raises on 8.1.4.1 and with the fix alike: nothing is logged and the
redirect is lost. Main keeps the redirect because it logs nothing. The fault is not specific to streaming:
[invalid_encoding_plain.rb](invalid_encoding_plain.rb) shows that `DebugExceptions` on main raises the encoding error for the same templates without
streaming, so the original error never reaches the log.

The PR stays as opened. If a maintainer asks for it, sending the redirect in an `ensure` around `log_error` keeps the redirect (tested, three more
lines). Lead, not built: the lost original error in `DebugExceptions` and `Template::Error#line_number`, old behaviour rather than an 8.2 regression.
