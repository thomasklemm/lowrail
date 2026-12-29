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
impact: "Unreleased 8.2 regression since 2026-12-26: requiring active_support/core_ext/class/attribute without active_support first raises a NameError. The released sucker_punch 3.3.0 and enumerate_it 4.2.1 don't load on their own, and Solidus core's specs don't load. A booted Rails app is unaffected. Main only, no released Rails version."
rank:
risky: false
state: in-review
pr:
note: "2026-12-29: found by the app-suite round of 2026-12-29 (Solidus). Open and post nothing: Thomas decides between this PR and a comment on 61069 (draft below). Same line as our closed 59623. skipkayhil closed that one because active_support must be required before a core extension. What differs now: 61061 has since merged this very line so that class/attribute can still be loaded on its own, 61069 removed it four hours later as no longer needed, and class_attribute itself now loads the tracker, which it didn't in November. Against it: 44 other files that load alone on 8-1 already failed on main before 61069, mostly core_ext/date and core_ext/time through ActiveSupport::Deprecation, and this doesn't fix them. No test, as in 61061: the test helper loads active_support first, so a test would need a subprocess."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61069"], hits: []}
passes: []
---

# Require `active_support/weak_set` in `descendants_tracker`

Since #61061, `class_attribute` loads `DescendantsTracker`, which uses `WeakSet` while its file loads. #61061 also required `active_support/weak_set` there, so that `active_support/core_ext/class/attribute` can still be loaded on its own. #61069 removed that require after fixing `rails/railtie`, and now loading the extension on its own raises:

```
$ ruby -Iactivesupport/lib -e 'require "active_support/core_ext/class/attribute"'
uninitialized constant ActiveSupport::DescendantsTracker::WeakSet (NameError)
```

It works on 8.1. [sucker_punch](https://github.com/brandonhilkert/sucker_punch/blob/98fefa21c06fb40460dafc59f50753069818187a/lib/sucker_punch/core_ext.rb#L2) and [enumerate_it](https://github.com/lucascaton/enumerate_it/blob/f39b662e2650d4e2ebb3905ef9b9a6e18ec7a1de/lib/enumerate_it.rb#L1) load the extension this way, so requiring either gem on its own fails on main.

This adds the require back. #59623 proposed the same line before `class_attribute` depended on it.

## For Thomas

What breaks: a gem can load a single Active Support extension without loading all of Active Support. On main, loading `class_attribute` that way stops with an error, because the file uses an internal class, `WeakSet`, that only `active_support` makes available.

What changes: the file that uses `WeakSet` loads it itself. In a Rails app nothing changes, because `active_support` is always loaded there.

The open question: a maintainer closed the same line in November and said gems must load `active_support` first. kamipo then merged the line for exactly this case and removed it four hours later as no longer needed. The comment leaves the decision to him; the PR proposes it.

### Alternative: comment on 61069

Since this removed the `weak_set` require, `require "active_support/core_ext/class/attribute"` on its own raises `uninitialized constant ActiveSupport::DescendantsTracker::WeakSet` again, which #61061 had avoided. The released sucker_punch 3.3.0 and enumerate_it 4.2.1 require it that way, so loading either gem without `active_support` first fails on main. Should the require come back, or should those gems require `active_support` first?
