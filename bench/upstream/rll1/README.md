# RLL1: a component rendered in a controller loses its locals

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 6dd69d54b2 (fork branch `renderable-controller-locals-2`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `render(component, locals: { title: "Home" })` in a controller: `title` is undefined in the layout. Without `locals:`, the layout
gets the local variables `renderable`, `locals`, `prefixes`, `template` and `layout`, so a helper named `template` or `layout` returns another value.

**Ordinary code that hits it:** a controller action that renders a component into a layout and passes the layout a value. No public app was found
failing.

**8.1 and neighbours:** 8.1 keeps the locals. On main, `render(renderable: component, locals: ...)` does too.

**Cause:** rails/rails 50623 (f26f56ed4e) replaces `locals:` with the whole options hash.

**Fix:** use the given `locals:`, else the options that aren't render options. The caller's hash isn't changed. `locals: nil` raises, as on 8.1.
The new `render(component, name: "x")` of 50623 still works, which is the one difference from 8.1 in the outputs.

**Looked left and right:** the other render paths of 50623. Found RIN1.

**Reviews:** Astra and Opus approve 6dd69d54b2. Astra rejected d4000237ff and 7b0b1961b2, the last because a Hash with a default value lost its
options. Neon is out: Gemini allowance used up.

[layout_locals.rb](layout_locals.rb) and its [outputs](runs). The full Action View and Action Pack suites pass.
