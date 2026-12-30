---
id: AJK1
repo: rails/rails
kind: fix
area: "Active Job, keyword arguments in job.arguments"
reviewer: amatsuda
branch: job-arguments-keyword-splat
head: "82fb4eaf7f804fc67018874e58f09aeeded264c0"
base: main
built_on: "71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9"
introduced_by: 60468
tracker: [rails/solid_queue#850, rails/rails#61168]
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/ajk1]
impact: "Unreleased 8.2 regression: splatting job.arguments into a method or block passes the keyword arguments as a positional Hash. Solid Queue 1.7.2, the default Active Job backend of new apps, raises an ArgumentError when a job with keyword arguments has a concurrency key that takes keywords; rubygems.org's webhook job breaks too. Main only, no released Rails version."
rank:
risky: false
state: superseded
pr:
note: "2026-12-30: superseded by rails/rails 61168 (amatsuda, merged 2026-12-30 14:11 UTC as 58a1222940), which answers our comment on 60468 with the same approach: KeywordArguments.[] sets the flag while Ruby honors it. Checked at 8d9d280172 on Ruby 4.1.0: our Solid Queue case, a splat into a method and the flag check rubygems.org uses work for new and restored jobs, a positional Hash stays positional, the serialized form is unchanged, and its new test fails on its parent. Solid Queue 1.7.2 on SQLite: 36 errors on its parent 712a3b0119, none with it (402 runs each). Active Job on the test, inline and async adapters without exceptions_test.rb, and Action Mailer: 0 failures. Astra found no blocker; the load-time check would warn on Ruby 4.4 (simulated). At Thomas's request the answer to the author is posted on 60468 (issuecomment-8212543626). Not run: the rubygems.org suite. Drop this item when it merges. Callers found 2026-12-29: Solid Queue concurrency keys that take keywords in at least 32 public apps (117 files searched; not all raise, since ->(*args, **kw) accepts the extra Hash), and gip-inclusion/rdv-insertion (failure confirmed with a simulation). perform_later, new and perform_now with *job.arguments still work on main; job.perform, methods and lambdas raise ArgumentError; a plain block silently uses the default. Held 2026-12-29: Rails main has no other use of Hash.ruby2_keywords_hash left, so restoring the flag would undo a deliberate removal. Thomas prefers a comment on the PR that removed it and fixes in the callers (Solid Queue has its own open PR; RGW1 is rubygems.org's). 2026-12-29: found by the app-suite round of 2026-12-29 (rubygems.org, 18 tests). Built on main 71e53a6a1e; pushed to the fork only. The flag was removed on purpose, because Ruby is deprecating ruby2_keywords, so whether to restore it is a judgement for Thomas and the maintainers. The splat can't work without the flag: Ruby checks it on the last Hash of the splat."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #60468","open PRs naming deserialize_hash, initialize that change activejob/lib/active_job/arguments.rb, activejob/lib/active_job/core.rb","rails/solid_queue#850 and what references it"], hits: ["references #60468: rails/solid_queue#850 (PR, open, kylekeesling): Pass keyword arguments to concurrency keys on Rails main"]}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "82fb4eaf7f804fc67018874e58f09aeeded264c0", date: 2026-12-29, verdict: approve, open: "text nits, all adopted verbatim; no full suite rerun by the reviewer"}
---

# Pass a job's keyword arguments as keywords when splatting `arguments`

#60468 keeps a job's keyword arguments in an `ActiveJob::Arguments::KeywordArguments`, so that Active Job no longer depends on `ruby2_keywords`, which [Ruby is deprecating](https://bugs.ruby-lang.org/issues/22205). Code that splats `job.arguments` still depended on the flag and now gets a positional Hash. [Solid Queue 1.7.2's concurrency keys](https://github.com/rails/solid_queue/blob/b9c646a8486ef3e76f70919568cac070276da0e1/lib/active_job/concurrency_controls.rb#L56) do this:

```ruby
class SyncJob < ApplicationJob
  limits_concurrency key: ->(contact, **) { contact }

  def perform(contact, notify: true)
  end
end

SyncJob.perform_later(contact, notify: false)
# ArgumentError: wrong number of arguments (given 2, expected 1)
```

The open rails/solid_queue#850 fixes that caller.

Flag the `KeywordArguments` as well so Ruby passes it as keywords in a splat. Active Job still recognizes it by class. Ruby plans to warn about `Hash.ruby2_keywords_hash` in verbose mode in 4.3, ignore the flag in 4.4 and remove the method in 4.5.

## For Thomas

What breaks: `job.arguments` is an Array whose last element holds the keyword arguments. In 8.1 that Hash carried a hidden Ruby flag, and `some_method(*job.arguments)` turned it back into keywords. Main replaced the flagged Hash with a Hash subclass, which Active Job recognizes but Ruby doesn't, so the same call now passes that subclass as an extra positional argument.

What changes: Active Job sets the flag on the subclass in the two places it creates one, for a new job and for a deserialized one. The class stays, so Active Job still serializes and performs jobs by class.

The open question: the author removed the flag on purpose. Ruby 4.4 is planned to make the flag do nothing, so callers have to move by then anyway. The case for this change is that 8.2 would otherwise break them without a deprecation or a CHANGELOG entry. The alternative is a CHANGELOG entry and a fix in each caller.
