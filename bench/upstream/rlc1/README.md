# RLC1: apps with flipflop don't boot, `reloaders.push` is gone

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix e7630902ab (fork branch `reloaders-push`), 2026-12-30, Ruby 4.1.0, flipflop 2.8.0.

**What breaks:** `Rails.application.reloaders` was an Array. On main it is a collection with `<<` but without `push`. flipflop (1.6 million
downloads) calls `app.reloaders.push` in its engine, so every app that loads it raises `NoMethodError` on boot.

**Cause:** rails/rails 57285 (8b754b56c9) replaced the Array so that `clear` and `delete` deactivate reloaders. It doesn't mention removed
methods, and it has no discussion.

**Fix:** add `push`. It takes several reloaders and returns the collection, like the Array.

**Rejected version:** 9ac240df6e made the collection an Array subclass. Astra showed that `dup.clear` then unregisters the hook of a live
reloader, and that `pop` and `delete_if` skip `deactivate`.

**Reviews:** Astra and Opus approve e7630902ab. Neon is out: Gemini allowance used up.

**Not restored:** the other Array methods. A code search found callers only for `unshift` and `delete_if`, in rails-dev-boost (last release
2014) and copies of it.

[flipflop_boot.rb](flipflop_boot.rb) boots a minimal app with the gem: 8.1 and the fix boot, main raises ([outputs](runs)).
