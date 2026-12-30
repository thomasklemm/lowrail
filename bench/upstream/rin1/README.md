# RIN1: `render(component)` raises when `render_in` forwards its arguments

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 85b085bf1b (fork branch `render-in-without-locals`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `render(component)` raises `ArgumentError: wrong number of arguments (given 2, expected 1)` when the object's `render_in`
passes its arguments on to a `render_in` that takes only the view context: `SimpleDelegator`, `def_delegators`, `def render_in(...)`, `*args`.

**Ordinary code that hits it:** an app with ViewComponent and the New Relic agent, whose instrumentation wraps `render_in(*args)`. Reproduced with
view_component 4.25.0 and newrelic_rpm 10.10.0: single components raise on main and render on 8.1; collections work on both.

**Cause:** rails/rails 50623 (f26f56ed4e) passes `locals:` to every `render_in` and retries without it only when the outer method's arity is 1.

**Fix:** pass `locals:` only when there are locals. A `render_in` without options is now deprecated only when it is given locals.

**Controllers:** a controller passes its own render options as locals (RLL1), so `render(component)` there needs both fixes.
[fix.txt](runs/fix.txt) is RIN1 plus RLL1, [fix-without-rll1.txt](runs/fix-without-rll1.txt) is RIN1 alone.

**Not fixed:** a forwarding wrapper around a one-argument `render_in` still raises when it is given locals. `def render_in(context, locals:)`
works on main and raises without locals after the fix, as on 8.1; the guide's example got a default.

**Looked left and right:** every arity check and `rescue ArgumentError` in the frameworks, and every caller of `render_in`. Found RLL1.

**Reviews:** Astra and Opus approve 85b085bf1b, after both rejected 18602b5555 (the component could run twice; the guide's example broke).
Neon is out: Gemini allowance used up.

[render_in.rb](render_in.rb) and its [outputs](runs). The full Action View suite passes alone, and Action View and Action Pack with RLL1 merged.
