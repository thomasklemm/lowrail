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

**Cost (2027-01-01):** on main a one-argument `render_in` also raises and rescues an exception on every render. Ruby 4.1.0, log level info,
main 1b3b4d07d9 and 8.1.4.1 run twice each, best of 15 blocks, in µs per `render(component)` with an empty component:

| `render_in` | Mode | 8.1 | main | RIN1 |
| --- | --- | --- | --- | --- |
| one argument | YJIT | 0.08, 0.08 | 11.7, 12.1 | 0.99 |
| one argument, 60 frames deeper | YJIT | 5.5, 5.7 | 56.8, 60.2 | 6.8 |
| takes keywords | YJIT | 0.07, 0.07 | 1.01, 1.05 | 1.00 |
| one argument | interpreter | 0.28, 0.28 | 11.9, 11.9 | 1.75 |

The rest over 8.1 is the render event, which 50623 added on purpose. [Script and output](cost-2027-01-01); `rin1v` there is a variant without the
options hash, 0.07 µs faster and not pursued.

**Order:** independent of RLL1. Astra ran both orders on 2027-01-01: no conflict, and both suites pass together. A component written for main's
unreleased guide, which relies on `locals:` always being there, needs a default after the fix; that is known and in the guide change.

**Reviews:** Astra and Opus approve 85b085bf1b, after both rejected 18602b5555 (the component could run twice; the guide's example broke).
Neon is out: Gemini allowance used up.

[render_in.rb](render_in.rb) and its [outputs](runs). The full Action View suite passes alone, and Action View and Action Pack with RLL1 merged.
