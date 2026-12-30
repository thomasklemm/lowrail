---
id: RGW1
repo: rubygems/rubygems.org
kind: fix
area: "app/jobs/notify_web_hook_job.rb: keyword arguments"
reviewer: colby-swandale
branch: webhook-job-keyword-arguments
head: "be7f9aee02f4412aade53982eaf61496dca2f4f1"
base: master
built_on: "be3340688555aced9a7b9e4637f0a4979708f77e"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/rgw1]
impact: "Webhook jobs depend on the ruby2_keywords flag, which Ruby is deprecating. Between rails/rails 60468 and 61168 every webhook job raised a NoMethodError on Rails main; since 2026-12-30 it works again."
rank:
risky: false
state: ready
pr: 7179
note: "2026-12-30: rails/rails 61168 restored the flag on Rails main, so webhook jobs no longer fail there and the PR body is out of date. New text proposed to Thomas; the change stays useful for when Ruby stops setting the flag. 2026-12-29: caller fix instead of AJK1, at Thomas's preference. He was given the commit link and approved opening it on 2026-12-29; the title and body went to the coordinating thread, not to him. AI policy: none against it; the repo has an AGENTS.md for agents and merges commits co-authored by Amp (e.g. be334068). No open PR touches the job or the flag. be7f9aee02 adds a test with an unflagged Hash on top of 2c4cf7a31d: CONTRIBUTING requires tests, Neon asked for it, and CodeRabbit had asked for the same test on the PR. The coordinating thread pushed it to the PR. On 8-1-stable it fails without the fix and passes with it, and the 7 tests of the file go from 7 errors to 0 on main. Their CI workflows still wait for a maintainer to approve them."
ownership: {date: 2026-12-29, checked: ["rubygems/rubygems.org issues and PRs naming NotifyWebHookJob, notify_web_hook_job or ruby2_keywords, open and closed","files of all 59 open PRs","master 5e2322fd1c still has the line"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "2c4cf7a31d2947421cb27e69517752653a88549d", date: 2026-12-29, verdict: approve, open: "two text corrections, both adopted; no full app suite or live GoodJob run by the reviewer"}
  - {reviewer: thomas, head: "2c4cf7a31d2947421cb27e69517752653a88549d", date: 2026-12-29, verdict: approve, open: "approval to open, given the commit link: 'Ja zu allem oben' in T-01a19978-214a-7547-8319-0117b72a0dc7"}
  - {reviewer: thomas, head: "be7f9aee02f4412aade53982eaf61496dca2f4f1", date: 2026-12-29, verdict: approve, open: "approval to push the test, 23:21 UTC in T-01a19978-214a-7547-8319-0117b72a0dc7: 'Test in rubygems.org#7179 pushen'"}
---

# Don't check for the Ruby 2 keywords flag in NotifyWebHookJob

`NotifyWebHookJob` takes its keyword arguments from the last argument, but only when it carries the `ruby2_keywords` flag. Rails main no longer sets that flag on a job's arguments (rails/rails#60468), so there every webhook job raises:

```
NoMethodError: undefined method 'fetch' for nil
```

[Ruby is deprecating the flag](https://bugs.ruby-lang.org/issues/22205) too.

`WebHook#fire` always passes keyword arguments, whether it runs the job immediately or enqueues it. Both Rails 8.1 and main put those arguments in the last Hash before the callbacks run, including for jobs already in the queue.
