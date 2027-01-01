---
id: SRY1
repo: ruby-shoryuken/shoryuken
kind: fix
area: "Active Job adapter"
reviewer: mensfeld
branch: accept-job-in-stopping
head: "29483b4acde8e2d67c715da4705be134385c95b9"
base: main
built_on: "88fd28eaea2d0965c47a63d3d64844c8a404518c"
tracker: [rails/rails#57472]
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c801-012d-76d3-abc1-8d1865ca0a24
evidence: [bench/upstream/stopping_job]
impact: "Active Job continuations break on Rails main: every checkpoint raises ArgumentError. Jobs are enqueued again at each checkpoint or fail, and a shutdown no longer interrupts them properly. Jobs that don't use ActiveJob::Continuable are not affected."
rank:
risky: false
contributing: "README: fork, feature branch, PR; no CONTRIBUTING, PR template or AI policy. By habit a CHANGELOG entry under Unreleased and specs"
ci: {head: "4d593c6440f44865527aa59932e3a57b0f5f0d4a", ran: ["bundle exec rspec, Ruby 4.1.0: 1065 examples, 0 failures", "bundle exec rake spec:integration, Ruby 4.1.0, on a5034d4598, which differs only in CHANGELOG.md: 237 of 238 pass; config/daemon fails on the base too and passes on both with Ruby 4.0.10", "yard-lint lib/ clean; rubocop reports nothing in the changed files (CI runs neither)"], skipped: ["Ruby 3.3, 3.4 and 4.0 for the full suites", "the integration suite on the exact head"]}
state: ready
pr: 1315
note: "2027-01-01: merged main 88fd28eaea for a CHANGELOG.md conflict, both sides kept, pushed without force; no other file changed against main than before. spec/lib/active_job: 143 examples pass, and the new one fails without the fix. 2026-12-30: opened with Thomas's OK. He also approved the fork; the commit is kept as bench/upstream/stopping_job/shoryuken.patch."
ownership: {date: 2026-12-30, checked: ["open PRs naming enqueue_after_transaction_commit?, stopping? that change CHANGELOG.md, lib/active_job/queue_adapters/shoryuken_adapter.rb","rails/rails#57472 and what references it"], hits: ["tracker: rails/rails#57472 (merged): Active Job: pass job to `stopping?` for fine-grained control over interruption","references rails/rails#57472: bensheldon/good_job#1775 (issue, open, mildred): feature: ability to cancel a running job","references rails/rails#57472: bensheldon/good_job#1913 (PR, open, bdewater-thatch): Make Active Job continuation jobs resilient against non-graceful shutdowns","references rails/rails#57472: rails/solid_queue#806 (issue, open, epugh): No supported way to cancel a job that is already executing!","references rails/rails#57472: karafka/karafka#3768 (PR, open, thomasklemm): Accept the job in KarafkaAdapter#stopping?"]}
passes:
  - {reviewer: astra, orb: TU-035NmtvUcBCtFSfITD4z6S, head: "a5034d4598f7c90e618041d79749a05296c29a20", date: 2026-12-30, verdict: changes, open: "text only: not every failed checkpoint enqueues the job again"}
  - {reviewer: opus, orb: TU-035NmtxNCNmWk2bIA6EDPo, head: "a5034d4598f7c90e618041d79749a05296c29a20", date: 2026-12-30, verdict: nits, open: "text; would drop the FIFO spec line, withdrawn later"}
  - {reviewer: opus, orb: TU-035NmtxNCNmWk2bIA6EDPo, head: "4d593c6440f44865527aa59932e3a57b0f5f0d4a", date: 2026-12-30, verdict: approve, open: "no must-fix; ran the example job on standard and FIFO queues"}
  - {reviewer: astra, orb: TU-035NmtvUcBCtFSfITD4z6S, head: "4d593c6440f44865527aa59932e3a57b0f5f0d4a", date: 2026-12-30, verdict: approve, open: "no must-fix; ran the example job on a standard queue"}
  - {reviewer: thomas, head: "4d593c6440f44865527aa59932e3a57b0f5f0d4a", date: 2026-12-30, verdict: approve, open: "saw what breaks, the diff link and what was not run; asked to open it"}
---

# Accept the job in ShoryukenAdapter#stopping?

Rails 8.2 (unreleased) passes the job to the queue adapter's `stopping?` at every continuation checkpoint, and its changelog asks adapters to accept it as an optional argument (rails/rails#57472). `ShoryukenAdapter#stopping?` takes none, so each checkpoint raises `ArgumentError`.

By default, Active Job tries to resume a job that fails after making progress. On Rails main this job therefore goes back to a standard SQS queue after its first and its second step, instead of finishing in one run:

```ruby
class ImportJob < ActiveJob::Base
  include ActiveJob::Continuable

  def perform
    step(:download) { }
    step(:parse) { }
    step(:save) { }
  end
end
```

A job that reaches a checkpoint before making progress fails.

`stopping?` now takes an optional job and ignores it, so nothing changes on Rails 8.1.

## For Thomas

What breaks: jobs that save their progress and can continue after a restart. At each save point Rails asks the gem "are we shutting down?". Rails 8.2 also hands over the job with that question, and the gem's method doesn't accept it, so the question itself raises an error.

What happens then: Rails treats the error as an interruption and puts the job back in the queue at each save point. The work still gets done, in many small runs. On a FIFO queue with the default wait, going back to the queue fails too, and the job starts over each time. Without any progress before the save point, the job fails.

What changes: the method accepts the job and ignores it, as Sidekiq and Solid Queue already do. Good Job accepts it too and uses it to check for pauses. Rails 8.1 calls it without the job, so nothing changes there.

Who is affected: only apps on unreleased Rails 8.2 that use this kind of job.
