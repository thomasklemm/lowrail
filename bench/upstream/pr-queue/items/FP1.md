---
id: FP1
repo: rails/rails
fork: thomasklemm/rails
kind: fix
area: Action View collection options
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
branch: collection-option-false-values
head: "c9ad5566f7adb3db05309883810f7d54c7ebb978"
base: main
built_on: "d0b049e3135e607a48c359957869917320914601"
introduced_by: "bbbc861f717689a0a28f031fe2176d0f8a6b07c7"
impact: "A Yes/No collection select can leave No unselected or enabled even though its predicate matches. Direct false works on both main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/options.rb, docs/upstream/forgotten-places-1230.md]
rank: 12
risky: false
contributing: "Read CONTRIBUTING and template. One change, explain why, failing regression test, no CHANGELOG for minor fixes. No CLA, sign-off or AI disclosure requested there. No AI_POLICY found."
ci: {head: "c9ad5566f7adb3db05309883810f7d54c7ebb978", ran: ["cd actionview && PARALLEL_WORKERS=2 BUNDLE_GEMFILE=$PWD/../../Gemfile bin/test (component bundle, 3475 runs, one Ruby 4.1 skip)", "rubocop _1.90.0_ actionview/lib/action_view/helpers/form_options_helper.rb actionview/test/template/form_options_helper_test.rb"], skipped: ["Full Rails bundle and hosted Buildkite not run. FileSystemResolver deliberately skips the non-main Ractor test on Ruby 4.1."]}
state: reviewed
pr:
note: "2026-12-30: Thomas told us to open it. Waits for a free slot, because GitHub allows 15 open Rails PRs per author. Search and differential in the linked record."
ownership: {date: 2026-12-30, checked: ["open PRs naming bbbc861f717689a0a28f031fe2176d0f8a6b07c7","open PRs naming extract_values_from_collection that change actionview/lib/action_view/helpers/form_options_helper.rb"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c9ad5566f7adb3db05309883810f7d54c7ebb978", date: 2026-12-30, verdict: approve, open: "Ran draft examples, grouped and builder paths, escaping, red/green test, ZJIT differential and lint. Checked Rails 6.1 source. No blockers."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c9ad5566f7adb3db05309883810f7d54c7ebb978", date: 2026-12-30, verdict: approve, open: "Opus 5.6 ran examples, suite subset, lint and differential including relations, mutation, callback order and custom collections. Verified commit history and exact text. Accepted map dispatch and local to avoid MapCompact. No blockers."}
  - {reviewer: thomas, head: "c9ad5566f7adb3db05309883810f7d54c7ebb978", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Keep false option values selected by a Proc

`options_from_collection_for_select([true, false], :itself, :to_s, ->(value) { !value })` leaves both options unselected. Passing `false` directly selects the second option. A `disabled` Proc has the same problem.

`filter_map` discards `false` even when the Proc matches. Compact the mapped values instead so that only `nil` is dropped.

## For Thomas

Collect the values of matching rows, then discard nils. Leave non-Proc selections alone. Both selects and grouped selects use this helper. Radio buttons and checkboxes test the predicate directly. The cross-framework search found FP2. See the search record for the original cop change and the custom collection boundary.
