# Queue adapters whose `stopping?` rejects the job (SRY1, KFK1)

Rails main passes the job to the queue adapter's `stopping?` at each continuation checkpoint. The adapters of
Shoryuken and Karafka take no argument there, so every checkpoint raises `ArgumentError`. The fix accepts an optional
job and ignores it. Both items are held for Thomas.

Shoryuken's commit is [shoryuken.patch](shoryuken.patch), because Thomas has no fork of it. Karafka's is on his fork,
branch `accept-job-in-stopping`. The fork's older branch `active-job-stopping-job` has the same code with a changelog
line and commit message that the reviews corrected.

## What happens on Rails main without the fix

`ArgumentError` is a `StandardError`, and Active Job resumes a job that raises one after making progress. So the
outcome depends on the job. In [outcomes.txt](runs/outcomes.txt), resumes have no wait and every send is captured in
memory and accepted, so a run after the first is a resume Active Job asked for. Both gems give the same results:

| Job | Rails 8.1 | Rails main, before | Rails main, after |
| --- | --- | --- | --- |
| one step | 1 run | 1 run | 1 run |
| three steps | 1 run | 3 runs, finishes | 1 run |
| cursor over 4 items | 1 run | 5 runs, finishes | 1 run |
| `checkpoint!` before any progress | 1 run | fails with `ArgumentError` | 1 run |
| `resume_errors_after_advancing = false`, three steps | 1 run | fails after step 1 | 1 run |
| shutdown after 2 of 4 items | interrupted, reason `:stopping`, 2 runs | never interrupted, 5 runs | interrupted, reason `:stopping`, 2 runs |

A resume can also be impossible to send. Active Job waits 5 seconds by default, and Karafka without Pro can't schedule.
On Kafka such a job raises `NotImplementedError` on main before the fix and starts over on every retry; after it, one
run finishes ([karafka_default_wait_retry_spec.rb](karafka_default_wait_retry_spec.rb)). A FIFO queue rejects the wait
too (`FifoDelayNotSupportedError`); both reviewers ran that case, and its output isn't kept here.

An earlier probe reported that a job repeats work and then fails. Its step ignored the saved cursor, which made it
repeat items and then reach a checkpoint without progress. A job that reads its cursor repeats nothing.

## With the real brokers

[specs.txt](runs/specs.txt) holds the results on Kafka and ElasticMQ, before and after. The `karafka_*` scripts here
print what they see and don't assert it, so read their output, not their exit status.

* Karafka's own `continuation_run_spec.rb` fails on main before the fix (the job starts 6 times, expected once) and
  passes after it.
* [karafka_stop_spec.rb](karafka_stop_spec.rb) stops the server during a job. Before the fix the job on main is never
  interrupted and sends 5 resumes; after it, as on 8.1, one interruption sends one resume with the saved cursor.
* Shoryuken's own `active_job/continuation/continuation_spec.rb`, which stops `shoryuken start` with real signals,
  fails on main before the fix and passes after it.
* Shoryuken's `continuation_fifo_spec.rb` passes on main even without the fix, because the error also resumes the job.
  Its own `stopping?` override now accepts the job, so on main it tests an interruption again.

## Where else

No other method in either gem overrides the adapter's `stopping?`. Karafka Pro uses the same adapter and defines none
of its own, so no Pro file changes. Sidekiq, Good Job and Solid Queue already accept the job.

## Setup

Ruby 4.1.0; Rails main `d0b049e313` and 8-1-stable `67d2846e2d`; Shoryuken `f8d3c03431`, Karafka `59caec9965`. Each
gem's base and head are worktrees under `/tmp/up` (`shoryuken-base`, `shoryuken`, and so on) next to `rails81` and
`rails`. `run.sh GEM base|head rails81|rails SPEC` runs one spec and builds the bundle that `outcomes.sh` uses.
