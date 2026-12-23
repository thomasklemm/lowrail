---
id: EH1
repo: ruby/error_highlight
kind: fix
area: ErrorHighlight.spot, Prism nodes
reviewer: "mame (author of ae50da6cc4), kddnewton (author of 1f81215834)"
thread: T-01a29d5a-c557-74b8-a6d7-77f537cd7a74
branch: thomasklemm/accept-prism-gem-nodes
head: "9ce0864c13"
base: master
built_on: "1f81215834"
introduced_by: "ae50da6cc4"
depends_on: []
stacked_on:
alternative_of:
impact: "Ruby 4.1 regression for every released Rails (7.2.4, 8.0.5.2, 8.1.4.1): an exception raised in a template shows the generic 500 page instead of the debug exceptions page in development, because ActionView::Template#spot passes a prism gem node and ErrorHighlight.spot now raises TypeError. Rails uses Ruby::Prism in Template#spot on main and both 8.x stable branches (rails/rails#59034, backported to 8-0-stable in #60713), in no release; 7-2-stable has no fix. Reaches every census app in development (none runs a Rails with the fix)."
evidence: [docs/upstream/ruby-4.1-rails-2026-12.md, bench/upstream/ruby-4.1-compat-2026-12/rails/raw-2026-12-22.tar.xz]
rank: 1
risky: false
pr: 90
state: merged
note: "2026-12-22: built on error_highlight master 1f81215834 (0.7.3 plus Prism compatibility), fork branch only, nothing posted. Ruby 4.1.0 ships error_highlight as a default gem on 2026-12-25, so this only helps released Rails on 4.1.0 if ruby/ruby syncs it before the release; otherwise in a 4.1.x. No AI policy in the repo (no CONTRIBUTING, no PR template, no AI_POLICY); ae50da6cc4 itself carries a Claude co-author trailer. Search: no open or closed issue or PR in ruby/error_highlight about prism gem nodes or 'Exception is expected'; issue 88 (release for 4.1.0) closed."
ownership: {date: 2026-12-22, checked: ["open PRs cross-referencing #85","open PRs naming spot that change Gemfile, lib/error_highlight/base.rb"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a29da1-6dfa-7039-a65e-23383fffaff7, head: "86de5522e0", date: 2026-12-22, verdict: changes, open: "Must-fix with exact replacements: Gemfile `gem \"prism\" if RUBY_VERSION >= \"4.1\"` (master Bundler omitted the test without it), `omit unless defined?(Ruby::Prism)` (Ruby 3.3's Prism 0.19 has no breadth_first_search), `node = Prism.parse(\"foo.bar(1)\\n\").value.statements.body.first`, drop the trailing code comment (restates the condition); body replaced with permalinks and without 'any'. Code approach approved: no ID matching in spot, no module-specific comparisons in Spotter, backtrace lookup still gated by PrismCompat. Probe: 98 gem-node cases (subclasses, frozen) match built-in nodes, no other deltas. Built preview2, master and 3.3.10; ran the file suite and bundle exec rake on both parsers; app check on 8.1.4.1 master: generic 500 to debug page highlighting .upcase. Separate, not this change: released Rails' own lookup can pick a wrong node when the bundled prism gem's node IDs differ from Ruby::Prism (1.to_s; nil.upcase highlights .to_s on master and preview2 with prism 2.1.0)."}
  - {reviewer: astra, orb: T-01a29da1-6dfa-7039-a65e-23383fffaff7, head: "9ce0864c13", date: 2026-12-22, verdict: approve, open: "Carried over by the builder: 9ce0864c13 differs from 86de5522e0 only by the four replacements adopted verbatim (git diff 86de552 9ce0864: Gemfile +1, base.rb comment removed, test omit and node line); commit message and author date unchanged. Builder rechecked bundle exec rake on master (123 tests, 1 existing omission, new test runs and errors against base 1f81215834 lib) and 4.0.10 (new test omitted)."}
  - {reviewer: thomas, head: "9ce0864c13", date: 2026-12-22, verdict: approve, open: "approved opening in chat after the diff and body links"}
---

# Accept nodes from the prism gem when Ruby::Prism is built in

Since ae50da6, `ErrorHighlight.spot` raises `TypeError: Exception is expected` for nodes from the prism gem when Ruby provides `Ruby::Prism`. Ruby 4.0 accepted them.

```ruby
require "error_highlight"
require "prism"
node = Prism.parse("foo.bar(1)\n").value.statements.body.first
ErrorHighlight.spot(node)
# Ruby 4.0.10: {first_lineno: 1, first_column: 3, last_lineno: 1, last_column: 7, ...}
# Ruby 4.1.0-preview2 and master: TypeError: Exception is expected
```

Accept both kinds of nodes. `Spotter` uses the supplied node's locations. This leaves backtrace lookup unchanged and cannot correct a caller's choice of node if parser IDs differ.

`ActionView::Template#spot` in Rails [8.1.4.1](https://github.com/rails/rails/blob/3f290b759c8e2ffe7c257951b1255740751355e4/actionview/lib/action_view/template.rb#L231-L247), [8.0.5.2](https://github.com/rails/rails/blob/235c597b100321b6bd2d62f8df63707f42b25b2d/actionview/lib/action_view/template.rb#L231-L247) and [7.2.4](https://github.com/rails/rails/blob/48e05e6355f9c617758df1ee4f8c3f555d0f3d74/actionview/lib/action_view/template.rb#L232-L248) passes a gem node. With `<%= nil.upcase %>` on Rails 8.1.4.1 the `TypeError` replaces the development debug page with a generic 500 page. Rails main and both 8.x stable branches use `Ruby::Prism` when available, unreleased.

## For Thomas

* **What breaks:** a Rails app on released Rails (8.1.4.1, 8.0.5.2, 7.2.4) and Ruby 4.1, in development: raise in a view (`<%= nil.upcase %>`) and you get "We're sorry, but something went wrong" instead of Rails' error page. Rails' own suites show it as 12 `TypeError: Exception is expected` errors in Action View and one Action Pack failure, on preview2 and master only.
* **Why:** Rails parses the template with the prism gem and asks error_highlight to highlight that node. Ruby 4.1's error_highlight only accepts nodes from `Ruby::Prism`, the parser inside the interpreter, which is a different class.
* **Change:** one extra `||` in the type check, a test that fails on 4.1 without it (omitted where `Ruby::Prism` is absent), and `gem "prism"` in the development Gemfile on 4.1 so the test runs under `bundle exec rake`.
* **Known limit (Astra):** when the bundle's prism gem numbers nodes differently from `Ruby::Prism`, released Rails' own lookup can pick the wrong node, for example highlight `.to_s` in `1.to_s; nil.upcase` (master and preview2 with prism 2.1.0). The fix restores the debug page; only Rails' `Ruby::Prism` change makes the highlight exact.
* **Checks:** error_highlight's suite with `--parser=parse.y` and `--parser=prism`, base 122 tests and head 123 (direct runs), and `bundle exec rake` on master (new test runs) and 4.0.10 (omitted), 0 failures, on 4.0.10, preview2 `30054fe83a` and master `cfdfa07f78`. The new test errors on master without the fix and passes on 4.0.10 either way. End to end: a fresh 8.1.4.1 app on master shows the debug page with `.upcase` highlighted once the patched gem is in its Gemfile; without it, the generic 500 page.
* **Timing:** error_highlight is a default gem, so it reaches Ruby 4.1.0 only if hsbt or mame sync it into ruby/ruby before 2026-12-25. Whether to open, and whether a 7-2-stable backport of Rails' `Ruby::Prism` change is the better route, is your call.
