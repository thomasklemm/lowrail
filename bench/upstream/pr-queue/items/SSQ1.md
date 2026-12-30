---
id: SSQ1
repo: rails/solid_queue
fork: thomasklemm/solid_queue
kind: perf
area: Job::Executable and Job::Schedulable
reviewer: rosa
thread: T-01a2c696-3320-7434-80d7-64c3441b09f1
branch: thomasklemm/initial-execution
head: "459d8ce0d385c089fed20897f09dcb2cacccd979"
base: main
built_on: "b9c646a8486ef3e76f70919568cac070276da0e1"
introduced_by: "46f2d7eda5326551d44405b48a199125ce2157c4"
depends_on: []
impact: "Six SQL statements become four for a single plain due or scheduled enqueue on PostgreSQL and MariaDB. A hypothetical 0.5 ms per round trip would save 1 ms of a 20 ms request with one enqueue. No app claim. Fails exactness on all three adapters."
evidence: [bench/upstream/solid_stack/ssq1_probe.rb, bench/upstream/solid_stack/ssq1.rb, bench/upstream/solid_stack/ssq1_wall.rb, bench/upstream/solid_stack/raw/ssq1-20261230.tar.xz]
rank: 2
risky: true
contributing: "No CONTRIBUTING, PR template or AI policy in the repository."
ci: {head: "459d8ce0d385c089fed20897f09dcb2cacccd979", ran: ["bundle exec rubocop --parallel", "bin/rails db:setup", "bin/rails test"], skipped: ["Local Ruby 4.1.0, Rails 8.1.4.1 only; no hosted matrix or MySQL 8. MariaDB semaphore test failed on both revisions."]}
state: held
note: "Local prototype only. A rescued execution lock timeout aborts the caller's PostgreSQL transaction. Callback reentry can prepare the same job first. Do not publish."
passes:
  - {reviewer: opus, orb: TU-035NcwkJsFq70QtmcNjif9, head: "459d8ce0d385c089fed20897f09dcb2cacccd979", date: 2026-12-30, verdict: changes, open: "Reject on PostgreSQL rescue semantics alone. Reproduced SQLite reentry but found no external caller relying on it."}
  - {reviewer: neon, orb: TU-035NcwkKGU9ZMNK4lBzyns, head: "459d8ce0d385c089fed20897f09dcb2cacccd979", date: 2026-12-30, verdict: changes, open: "Reject. Also reproduced same-instance reentry, execution callback rollback and zero-argument override failures on SQLite."}
---

# Skip the savepoint for a job’s initial ready or scheduled execution

Enqueuing one job wraps the ready or scheduled execution insert in a savepoint. This adds two database round trips to a plain `perform_later`.

The creation callback inserts the execution directly when the association isn't cached. Later dispatches, releases and retries still use `create_or_find_by!` so they can reuse an existing execution.

## For Thomas

Do not send this draft. Even if nobody reenters the callback, a PostgreSQL caller can lose its own writes.

### The prototype removes two statements

Warmed `perform_later`: `BEGIN`, job insert, `SAVEPOINT`, execution insert, `RELEASE`, `COMMIT` on both bases. The prototype omits the savepoint and release. Blocked executions still use the fallback.

Elapsed µs per enqueue, Ruby 4.1.0 (149c31e378) YJIT, Rails 8.1.4.1, Intel Xeon 2.60 GHz, CPU 4. Local TCP or a loopback TCP proxy sleeping 0.5 ms per server-to-client read. Thread scheduling and forwarding add overhead; this is not a calibrated 0.5 ms RTT.

| Database | Connection | Job | Base | Prototype | Paired change (95% CI) | A/A (95% CI) |
| --- | --- | --- | ---: | ---: | --- | --- |
| PostgreSQL 17.12 | local | due | 1100 | 960 | −13.7% [−15.6, −11.9] | +3.4% [−2.2, +6.1] |
| PostgreSQL | local | scheduled | 1078 | 957 | −10.2% [−13.2, −6.8] | −0.5% [−3.8, +2.8] |
| PostgreSQL | delayed | due | 5811 | 4223 | −27.3% [−28.1, −26.7] | −0.1% [−1.5, +1.8] |
| PostgreSQL | delayed | scheduled | 6104 | 4415 | −27.5% [−29.0, −25.6] | −0.3% [−2.8, +1.9] |
| MariaDB 11.8.10 | local | due¹ | 1112 | 932 | −12.0% [−18.0, −8.7] | −0.3% [−5.7, +6.0] |
| MariaDB | local | scheduled | 1036 | 868 | −15.8% [−17.7, −12.4] | −2.3% [−4.9, +5.3] |
| MariaDB | delayed | due¹ | 5576 | 4014 | −27.7% [−28.5, −27.1] | +0.3% [−1.7, +1.1] |
| MariaDB | delayed | scheduled | 5745 | 4097 | −28.1% [−28.9, −27.3] | −0.8% [−2.5, +0.3] |

¹ Diagnostic only: JIT counters moved in 1 of 90 local windows and 3 of 90 delayed windows. All other rows were flat. No timing claim for those two rows.

Run `taskset -c 4 ruby bench/upstream/solid_stack/ssq1.rb BASE_DIR HEAD_DIR postgres yjit` from Lowrail, then repeat with `mysql`. Three persistent workers, 30 rounds in shuffled serial order, GC off during each monotonic window (60 local or 10 delayed enqueues). The [archive](https://github.com/thomasklemm/lowrail-data/blob/7f16bbb1147bf188f9f2856686694539e40bb441/bench/upstream/solid_stack/raw/ssq1-20261230.tar.xz) includes `results/stats.rb`: run on the two top-level JSONL files. It uses `script/upstream-bench`'s median log ratios against both bases and 5,000 whole-round bootstrap samples, with elapsed time in place of thread CPU time. Base is the median log midpoint of the controls; the paired changes need not equal ratios of displayed times.

Earlier diagnostics remain under `first/` (1,500 local warmups, no 45 short windows, YJIT and ZJIT; review probes overlapped MariaDB ZJIT) and `second/` (1,500 with short windows; MariaDB delayed due A/A excluded zero). JIT counters moved in several cells. The table uses the complete last YJIT run with 5,000 local warmups. No Ruby master, Rails main or upstream body benchmark for this rejected prototype.

### The savepoint changes which writes survive

* Hold `LOCK solid_queue_ready_executions IN ACCESS EXCLUSIVE MODE` on another connection. Inside `SolidQueue::Job.transaction`, set `SET LOCAL lock_timeout = '50ms'`, enqueue immediately, rescue `SolidQueue::Job::EnqueueError` and count jobs. Base rolls back just the failed execution insert: the count works and committing leaves one job with no execution. The prototype's count raises `PG::InFailedSqlTransaction`. This protection does not cover a failure of the job insert itself.
* In `ActiveSupport.on_load(:solid_queue_record)`, register an inherited `after_create` that calls `prepare_for_execution` on the new job or `SolidQueue::Job.find(id)` before the normal callback. Base keeps the one execution. The prototype raises `EnqueueError` wrapping `RecordNotUnique` for both due and future jobs, even on the same instance. No external caller of this hook pattern established.
* On SQLite, PostgreSQL and MariaDB, an execution `after_create` raising `ActiveRecord::Rollback` also changes from no execution to a ready one. A zero-argument `dispatch` override starts raising `ArgumentError`. Ordinary nested `after_enqueue`, bulk, semaphore block/discard, commit/rollback, retry, claimed release, redispatch, autosave and repeated preparation on the original instance matched.

An exact version needs to preserve the caller's transaction on execution errors, the scope of callback rollbacks, conflict recovery even before the first callback finishes, and the existing public signatures. Checking the association cache catches autosave only. Moving the savepoint around both inserts changes which rows survive. `insert_all` skips execution callbacks and changes the result. No small exact fix found.

The creation flag selects the direct insert only on an uncached association. The shared methods keep the fallback for later transitions (`46f2d7e`, Mission Control). This adds two branches: `flog` for `ready` and `schedule` each rises from 1.0 to 5.0; `prepare_for_execution` and `dispatch` stay at 3.4. No RuboCop Metrics offenses on either revision. Both reviewers rated the approach L2. Open #833 changes the due decision (no discussion or reviews when checked). Of newer PRs through #852, #835 changes single and bulk enqueue. Neither removes these savepoints.

Reproduce in two disposable Solid Queue checkouts of `built_on`, applying the archive's `ssq1.patch` to the second. Use the archived lock in `gemfiles/`, set `BUNDLE_GEMFILE` to the absolute `gemfiles/rails_8_1.gemfile`, `RAILS_ENV=test` and `TARGET_DB=sqlite`, `postgres` or `mysql`. Run `bin/rails db:setup` and `ruby /path/to/ssq1_probe.rb` from each root with no database URL overrides. The probe clears test rows. PostgreSQL and SQLite suites passed with 2 and 10 skips respectively. MariaDB had one skip and one failure: `bin/rails test test/models/solid_queue/semaphore_test.rb:141` returned “Record has changed since last read” on both revisions.
