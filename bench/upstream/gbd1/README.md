# GBD1: `body:` of a GET test request ends up in the URL

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 44107093a4 (fork branch `integration-get-body-3`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `get "/search", body: { q: "rails" }, as: :json` in an integration test requests `/search?{"q":"rails"}` without a body. The
documentation of the option says "Parameters to always send as the request body".

**Ordinary code that hits it:** a test of a search endpoint that reads a JSON body on GET. Rare.

**8.1 and neighbours:** 8.1 has no `body:` option and raises. `post`, `delete` and `head` on main send it as the body.

**Cause:** rails/rails 57140 (3c99a378ad) passes the body to rack-test as `:params`, which becomes the query string of a GET request.

**Fix:** pass it as `:input`, encoded with rack-test's own methods, so GET sends what POST sends. Of 525 combinations of body, content type and query,
35 differ from POST: all set a multipart content type by hand and send no file.

**Looked left and right:** the other methods and the rest of 57140. Found AJC1.

**Reviews:** Astra and Opus approve 44107093a4. Astra rejected ff34227a36 (array keys and uploads were encoded differently from POST) and
487080db8c (failed on rack-test 0.6.3, the oldest version the gemspec allows). Neon is out: Gemini allowance used up.

[get_body.rb](get_body.rb) and its [outputs](runs). The full Action Pack suite passes.
