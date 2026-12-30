# AJC1: test requests with `as: :json` and no params are no longer JSON

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 3508749aa1 (fork branch `json-content-type-without-params`), 2026-12-30, Ruby 4.1.0.

**What breaks:** in an integration test or request spec, `delete "/api/tasks/1", as: :json` is sent as `application/x-www-form-urlencoded`. A
controller that accepts only JSON answers 415, so the test fails after the upgrade although the app is fine.

**Ordinary code that hits it:** a test that calls a JSON API without params, for a controller that checks the content type.
[Hirley/task_keeper_api](https://github.com/Hirley/task_keeper_api) at 4b289e5: its 38 API examples pass on 8.1, 8 fail on main, and all pass
with the fix. For the run, the app's `ruby` line and lockfile were removed and `rails` pointed at the three trees.

**8.1 and neighbours:** 8.1 sends JSON. On main, the same request with params is still JSON, and controller tests (`ActionController::TestCase`)
still set the content type of `as:` with or without params.

**Cause:** rails/rails 57140 (3c99a378ad) sets the content type only when there is a body. Its description and discussion don't mention that.

**Fix:** always set it, as before. The deliberate change of 57140 stays: `get` with params and `as: :json` is a GET with a query string.
A GET with params now also has a JSON content type, so parameter wrapping adds an empty wrapper key, as 8.1 does for a GET without params.

**Looked left and right:** the rest of 57140, controller tests, `follow_redirect!` (goes through the same method) and the other encoders. Found one
more fault in 57140, `body:` on a GET request (GBD1).

**Reviews:** Astra (7,040 requests per tree) and Opus approve 3508749aa1. Neon is out: Gemini allowance used up.

[as_json.rb](as_json.rb) and its [outputs](runs). The full Action Pack suite passes.
