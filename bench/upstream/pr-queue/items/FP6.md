---
id: FP6
repo: rails/rails
fork: thomasklemm/rails
kind: fix
area: Action View form_for
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
branch: keep-form-for-options
head: "d08129716f65c23cc636c6a89e29af216b5eb34d"
base: main
built_on: "d0b049e3135e607a48c359957869917320914601"
introduced_by: "4997cc7f86eba7a5f79dfc440efab677ef951797"
impact: "Two posts get the same form ID on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, bench/upstream/forgotten-places-1230/forms.rb, bench/upstream/forgotten-places-1230/fp6-d0812971-zjit.txt, docs/upstream/forgotten-places-1230.md]
rank: 17
risky: false
contributing: "Read CONTRIBUTING and template. One change, explain why, failing regression test, no CHANGELOG for minor fixes. No CLA, sign-off or AI disclosure requested there. No AI_POLICY found."
ci: {head: "d08129716f65c23cc636c6a89e29af216b5eb34d", ran: ["cd actionview && PARALLEL_WORKERS=2 BUNDLE_GEMFILE=$PWD/../../FormsGemfile bin/test --verbose (component bundle, 3475 tests, one skip)", "rubocop _1.90.0_ actionview/lib/action_view/helpers/form_helper.rb actionview/test/template/form_helper_test.rb"], skipped: ["Full Rails bundle and hosted Buildkite not run. FileSystemResolver non-main Ractor test skips Ruby 4.1."]}
state: reviewed
pr:
note: "Includes FP7 via the same helper. Thomas approved opening. The coordinator opens it when a Rails slot frees up."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #43421","open PRs naming form_for, apply_form_for_options!, html_options_for_form_with that change actionview/lib/action_view/helpers/form_helper.rb"], hits: ["names form_for, changes its file (2 open PRs name it): rails/rails#44275 (PR, open, seanpdoyle): `form_with`: close tag when block omitted","names form_for, changes its file (2 open PRs name it): rails/rails#52834 (PR, open, cirdes): Add an `attributes` method to all input tags to make input options accessible without the tags"]}
passes:
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c5b30fce71798ad92e90543d38644bdf2299d43a", date: 2026-12-30, verdict: approve, open: "Verified draft, model test, delegation and fresh renders. Model case alone does not cover fetch."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c5b30fce71798ad92e90543d38644bdf2299d43a", date: 2026-12-30, verdict: changes, open: "Restoring html.delete passed. Cover symbol delegation too."}
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "afd43d48f04ede1cbab926fa93f3c426aeebeee4", date: 2026-12-30, verdict: approve, open: "Verified both second-call assertions, symbol path, focused ZJIT run and exact body. No blockers."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "afd43d48f04ede1cbab926fa93f3c426aeebeee4", date: 2026-12-30, verdict: approve, open: "Opus 5.6 checked 19404 combinations per tree, builder gems, exact body and red, green and restored deletion against final test. No blockers."}
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "d08129716f65c23cc636c6a89e29af216b5eb34d", date: 2026-12-30, verdict: approve, open: "Approved bracket read and body with the required sentence on hash defaults, applied verbatim. Verified ordinary and default-proc cases."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "d08129716f65c23cc636c6a89e29af216b5eb34d", date: 2026-12-30, verdict: approve, open: "Opus 5.6 approved exact revised head and body. Rechecked differential, Parameters, tests, 20 gems and Rails callers. No ordinary dependency on custom defaults found."}
  - {reviewer: thomas, head: "d08129716f65c23cc636c6a89e29af216b5eb34d", date: 2026-12-30, verdict: approve, open: "saw what breaks and the commit link; approved opening it when a slot frees up; saw the previous head and was told that one line would still be simplified"}
---

# Keep form_for options local to each form

When two forms share options, the edit form can reuse the new form's ID and class and lose `data-remote`:

```ruby
options = { remote: true, html: {} }
form_for(Post.new, options) { |f| f.text_field :title }
form_for(@post, options) { |f| f.text_field :title }
```

Build the defaults on a copy and merge the HTML attributes without changing the caller's hash. Read `:remote` without deleting it in `form_with` too, since `form_for` passes the HTML hash through for a string or symbol.

If the HTML hash defines a default, reading a missing `:remote` key now uses that default.

## For Thomas

For model forms, changing the original HTML hash inside the block no longer changes the form. Changing `f.options[:html]` still does. A custom HTML hash subclass can become a plain hash inside the builder. `4997cc7f86` introduced FP7's nested deletion; mutation of top-level options predates it. See the linked searches and allocation control.
