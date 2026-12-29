---
id: WSR1
repo: rails/rails
kind: fix
area: "Active Support, standalone require of core_ext/class/attribute"
reviewer: kamipo
branch: descendants-tracker-require-weak-set-again
head: "7e5e2043bdcdc8b1e0ef2da4839cfaa41b77fb36"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 61069
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/app_suites/class_attribute_alone.rb]
impact: "Not a Rails regression. Requiring active_support/core_ext/class/attribute without active_support first worked on 8.1 and raises a NameError on main since 2026-12-26. sucker_punch 3.3.0, enumerate_it 4.2.1 and Solidus core do that. Rails documents that active_support comes first, so the callers need the fix. A booted Rails app is unaffected."
rank:
risky: false
state: closed
pr:
note: "Dropped 2026-12-29 before opening; nothing was posted. The maintainers settled this exact case: on 61061 skipkayhil objected inline (discussion_r5062568729) that active_support must be required before a core extension, as on our closed 59623; kamipo agreed and removed the line in 61069, whose body says so; 61070 (97ccb37a3a, merged) put the requirement into the core extensions guide, whose 8.1 examples already follow it. We first missed the inline comments and reported this as a regression. Remaining work, held until the 8.2 beta: one require in sucker_punch, enumerate_it and Solidus core, as in our ransack fix (1792)."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61069"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "7e5e2043bdcdc8b1e0ef2da4839cfaa41b77fb36", date: 2026-12-29, verdict: changes, open: "code is sound in all 24 load orders it tried; recommends neither a PR nor a comment, because the maintainers removed the line deliberately"}
---

# Require `active_support/weak_set` in `descendants_tracker`

Dropped draft, kept for the record; its premise is wrong (see the note).

Since #61061, `class_attribute` loads `DescendantsTracker`, which uses `WeakSet` while its file loads. #61061 also required `active_support/weak_set` there, so that `active_support/core_ext/class/attribute` can still be loaded on its own. #61069 removed that require after fixing `rails/railtie`, and now loading the extension on its own raises:

```
$ ruby -Iactivesupport/lib -e 'require "active_support/core_ext/class/attribute"'
uninitialized constant ActiveSupport::DescendantsTracker::WeakSet (NameError)
```

It works on 8.1. [sucker_punch](https://github.com/brandonhilkert/sucker_punch/blob/98fefa21c06fb40460dafc59f50753069818187a/lib/sucker_punch/core_ext.rb#L2) and [enumerate_it](https://github.com/lucascaton/enumerate_it/blob/f39b662e2650d4e2ebb3905ef9b9a6e18ec7a1de/lib/enumerate_it.rb#L1) load the extension this way, so requiring either gem on its own fails on main.

This adds the require back. #59623 proposed the same line before `class_attribute` depended on it.

## For Thomas

Loading `class/attribute` alone worked on 8.1. Rails now explicitly requires `active_support` first. The maintainers considered this exact case and removed the require deliberately. Fix the callers.
