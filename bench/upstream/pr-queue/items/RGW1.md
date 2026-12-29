---
id: RGW1
repo: rubygems/rubygems.org
kind: fix
area: "app/jobs/notify_web_hook_job.rb: keyword arguments"
reviewer: colby-swandale
branch: webhook-job-keyword-arguments
head: "2c4cf7a31d2947421cb27e69517752653a88549d"
base: master
built_on: "be3340688555aced9a7b9e4637f0a4979708f77e"
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c362-2473-7447-aa78-eeb6e799bafd
evidence: [bench/upstream/rgw1]
impact: "On Rails main (8.2) every rubygems.org webhook job raises a NoMethodError, so no webhook is delivered; 18 of its tests fail. Production runs 8.1, where nothing changes. Prepares the app for the 8.2 upgrade."
rank:
risky: false
state: in-review
pr:
note: "2026-12-29: caller fix instead of AJK1, at Thomas's preference. Open and post nothing until he has seen the diff. AI policy: none against it; the repo has an AGENTS.md for agents and merges commits co-authored by Amp (e.g. be334068). No open PR touches the job or the flag."
passes:
  - {reviewer: astra, orb: T-01a2c399-ecb3-74d9-8889-e95fc2e593f6, head: "2c4cf7a31d2947421cb27e69517752653a88549d", date: 2026-12-29, verdict: approve, open: "two text corrections, both adopted; no full app suite or live GoodJob run by the reviewer"}
---

# Don't check for the Ruby 2 keywords flag in NotifyWebHookJob

`NotifyWebHookJob` takes its keyword arguments from the last argument, but only when it carries the `ruby2_keywords` flag. Rails main no longer sets that flag on a job's arguments (rails/rails#60468), so there every webhook job raises:

```
NoMethodError: undefined method 'fetch' for nil
```

[Ruby is deprecating the flag](https://bugs.ruby-lang.org/issues/22205) too.

`WebHook#fire` always passes keyword arguments, whether it runs the job immediately or enqueues it. Both Rails 8.1 and main put those arguments in the last Hash before the callbacks run, including for jobs already in the queue.
