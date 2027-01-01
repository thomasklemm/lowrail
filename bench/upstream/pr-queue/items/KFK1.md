---
id: KFK1
repo: karafka/karafka
kind: fix
area: "Active Job adapter"
reviewer: mensfeld
branch: accept-job-in-stopping
head: "6f0812ff9f9e4b7bd7efcebd6998490ea78bd777"
base: master
built_on: "7dba27493907c862e59ec7ec74f2ea2a010434a8"
tracker: [rails/rails#57472]
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c801-012d-76d3-abc1-8d1865ca0a24
evidence: [bench/upstream/stopping_job]
impact: "Active Job continuations break on Rails main: every checkpoint raises ArgumentError. Jobs are enqueued again at each checkpoint or fail, and a shutdown no longer interrupts them properly. Jobs that don't use ActiveJob::Continuable are not affected."
rank:
risky: false
contributing: "CONTRIBUTING: PR with tests; the description explains the change and gives steps to execute it. No PR template or AI policy. By habit a CHANGELOG line under the unreleased version. Changes to Pro files transfer copyright; this touches none"
ci: {head: "7c85e192af339562ae06e9ab9ec2b5fef23f3df0", ran: ["bin/tests, Ruby 4.1.0, on 45150e14fc, which differs only in CHANGELOG.md: regular, fork and pro, 0 failures", "rubocop and yard-lint lib/ on 45150e14fc: clean", "bin/integrations integrations/rails/, Ruby 4.1.0: 57 of 57 pass", "bin/integrations strategies/aj, Ruby 4.1.0: all OSS specs pass"], skipped: ["all Pro integration specs: they need a paid license token; one of them calls the adapter's stopping? without a job", "the other OSS integration specs: not run, none calls the adapter's stopping?", "Ruby 3.3, 3.4 and 4.0", "JRuby", "lostconf, license checksum and multi-broker jobs"]}
state: ready
pr: 3768
note: "2027-01-01: merged master 7dba274939 for another CHANGELOG.md conflict, both sides kept, pushed without force; no other file changed against master than before. The adapter test passes with the fix and fails without it. 2026-12-31: merged master 38adac15 to clear a conflict in CHANGELOG.md, both sides kept, pushed without force; diff against master unchanged. The adapter test passes with the fix and fails without it on that merge; the full suite needs Kafka and was left to their CI. 2026-12-30: opened with Thomas's OK. No Pro file defines or overrides the adapter's stopping?; Pro uses this adapter, so it gets the fix too."
ownership: {date: 2026-12-30, checked: ["open PRs naming stopping? that change CHANGELOG.md, lib/active_job/queue_adapters/karafka_adapter.rb","rails/rails#57472 and what references it"], hits: ["names stopping?, changes its file (1 open PRs name it): karafka/karafka#3153 (PR, open, mensfeld): Ractor-based deserialization engine (#2938/#3152)","tracker: rails/rails#57472 (merged): Active Job: pass job to `stopping?` for fine-grained control over interruption","references rails/rails#57472: bensheldon/good_job#1775 (issue, open, mildred): feature: ability to cancel a running job","references rails/rails#57472: bensheldon/good_job#1913 (PR, open, bdewater-thatch): Make Active Job continuation jobs resilient against non-graceful shutdowns","references rails/rails#57472: rails/solid_queue#806 (issue, open, epugh): No supported way to cancel a job that is already executing!"]}
passes:
  - {reviewer: astra, orb: TU-035NmtvUcBCtFSfITD4z6S, head: "45150e14fc21c0a8e89de672f1b83f6db28fbf98", date: 2026-12-30, verdict: changes, open: "text only: Karafka without Pro cannot send a resume with the default wait"}
  - {reviewer: opus, orb: TU-035NmtxNCNmWk2bIA6EDPo, head: "45150e14fc21c0a8e89de672f1b83f6db28fbf98", date: 2026-12-30, verdict: changes, open: "the same, measured on Kafka"}
  - {reviewer: opus, orb: TU-035NmtxNCNmWk2bIA6EDPo, head: "7c85e192af339562ae06e9ab9ec2b5fef23f3df0", date: 2026-12-30, verdict: approve, open: "no must-fix; saw the body before the last wording fix"}
  - {reviewer: astra, orb: TU-035NmtvUcBCtFSfITD4z6S, head: "7c85e192af339562ae06e9ab9ec2b5fef23f3df0", date: 2026-12-30, verdict: approve, open: "commit approved; body approved with its replacement of the second paragraph, adopted verbatim"}
  - {reviewer: thomas, head: "7c85e192af339562ae06e9ab9ec2b5fef23f3df0", date: 2026-12-30, verdict: approve, open: "saw what breaks, the diff link and what was not run; asked to open it"}
---

# Accept the job in KarafkaAdapter#stopping?

Rails 8.2 (unreleased) passes the job to the queue adapter's `stopping?` at every continuation checkpoint, and its changelog asks adapters to accept it as an optional argument (rails/rails#57472). `KarafkaAdapter#stopping?` takes none, so each checkpoint raises `ArgumentError`.

By default, Active Job tries to resume a job that fails after making progress. With `self.resume_options = { wait: 0 }`, the job is produced to the topic again at each such checkpoint. With the default wait and without Karafka Pro, resuming raises `NotImplementedError`, so the job starts over on every retry. A job that reaches a checkpoint before making progress fails.

To see it, point the Gemfile of `rails81_pristine/with-active_job_continuation` at Rails main and run `continuation_run_spec.rb`: `ContinuableJob` starts 6 times instead of once. With this change it starts once.

`stopping?` now takes an optional job and ignores it, so nothing changes on Rails 8.1.

## For Thomas

What breaks: jobs that save their progress and can continue after a restart. At each save point Rails asks the gem "are we shutting down?". Rails 8.2 also hands over the job with that question, and the gem's method doesn't accept it, so the question itself raises an error.

What happens then: Rails treats the error as an interruption and tries to put the job back in the queue at each save point. If the job is set to resume without a wait, the work still gets done, in many small runs. With the default wait and without Karafka Pro, that fails too, and the job starts over each time. Without any progress before the save point, the job fails.

What changes: the method accepts the job and ignores it, as Sidekiq and Solid Queue already do. Good Job accepts it too and uses it to check for pauses. Rails 8.1 calls it without the job, so nothing changes there.

Who is affected: only apps on unreleased Rails 8.2 that use this kind of job.
