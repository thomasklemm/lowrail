# AJK1: a job's keyword arguments when `job.arguments` is splatted

Rails main 71e53a6a1e, 8-1-stable db792e9640, fix 82fb4eaf7f (fork branch `job-arguments-keyword-splat`), 2026-12-29.
Found by rubygems.org's suite in the [app-suite round](../../../docs/upstream/app-suites.md).

**Cause:** 9b973bf12 (rails/rails 60468) replaced the Hash flagged for `ruby2_keywords` at the end of `job.arguments`
with `ActiveJob::Arguments::KeywordArguments`. Its parent ff039b8e7 passes
[job_arguments_splat.rb](../app_suites/job_arguments_splat.rb), 9b973bf12 fails it. The PR names the class of
`arguments.last` as the only observable difference and doesn't mention splatting.

**Fix:** also flag the `KeywordArguments`, in `Core#initialize` and `Arguments#deserialize_hash`.

## Results

| Suite, Ruby 4.1.0 | main + the new test | fix |
| --- | --- | --- |
| Active Job, seven adapters (async, inline, queue_classic, resque, sneakers, backburner, test) | 1 error each, the new test | 0 |
| Action Mailer, 292 runs | 0 | 0 |
| rubygems.org webhook tests, 95 runs | 18 errors, 2 failures | 0 errors, the same 2 failures (timestamp precision, unrelated) |
| Solid Queue 1.7.2 (b9c646a), 402 runs, SQLite, run twice | 36 errors in both runs | 0 in both runs |

Solid Queue's dummy app needs one setting changed on both sides to boot on main: `show_exceptions = :none` for `false`.
Its 36 errors are all `ArgumentError: wrong number of arguments (given 2, expected 1)`.

[kw_probe.rb](kw_probe.rb) compares new and restored jobs across ten argument shapes on Ruby 4.0.10 and 4.1.0
([runs](runs)). With the fix every call gets the same arguments as on 8-1-stable, and only the class of the last
element differs. `Hash.ruby2_keywords_hash` keeps the subclass. A positional Hash stays positional, alone or before
keywords. The serialized form is the same on all three trees. A `dup` of the last element loses the flag, as on 8.1.

## Which calls and callers break

`KJ` performs `(id, notify: :default)` and was enqueued with `notify: false` ([splat_forms.rb](splat_forms.rb), run on both trees, Ruby 4.0.10):

| Call | main |
| --- | --- |
| `KJ.perform_later(*job.arguments)`, `KJ.new(*job.arguments)`, `KJ.perform_now(*job.arguments)` | works, `notify: false` |
| `job.perform(*job.arguments)`, a method, a lambda | `ArgumentError` |
| a plain block | silently uses `notify: :default` |

8-1-stable passes the keywords in all of them.

Public callers, from the code search the coordinating thread (T-01a19978-214a-7547-8319-0117b72a0dc7) ran on 2026-12-29:

* Solid Queue concurrency keys that take keywords: 32 apps, among the 117 files that
  `limits_concurrency language:ruby path:app/jobs "**"` returned. A lower bound, because keys without `**` were not searched.
  Not all of them raise on main: a key like `->(*args, **kw)` accepts the extra Hash. The search counted 59 jobs in 33
  repositories, including iheanyi/scanarr, which runs Sidekiq and defines `limits_concurrency` as a no-op.
* gip-inclusion/rdv-insertion splats `job.arguments` into `lock_key(participation_id:, **)` and `job_timestamp(timestamp:, **)`,
  and its France Travail jobs are enqueued with keywords. The coordinating thread confirmed the failure with a simulation on
  main and 8.1.4.1, not in the app.

## Ruby's deprecation

[Feature 22205](https://bugs.ruby-lang.org/issues/22205), accepted by matz on 2026-08-06; read on 2026-12-29:

| Ruby | `Module#ruby2_keywords`, `Proc#ruby2_keywords` | `Hash.ruby2_keywords_hash`, `Hash.ruby2_keywords_hash?` |
| --- | --- | --- |
| 4.1 | deprecated in the documentation | deprecated in the documentation |
| 4.2 | warn in verbose mode | no warning |
| 4.3 | warn | warn in verbose mode |
| 4.4 | removed | warn; the flag does nothing (`?` returns false, the other returns a plain copy) |
| 4.5 | | removed |

Neither Hash method warns on 4.0.10 or 4.1.0 with `-w` and `Warning[:deprecated] = true` (run). Ruby master 941f90bf95
has the same two functions without a warning (read in `hash.c`, not run).

**No way without the flag:** for `method(*array)` Ruby looks only at the flag of the last Hash
(`RHASH_PASS_AS_KEYWORDS` in `vm_args.c`), not at its class or any method on it.

**Risk on Ruby 4.4:** if the "plain copy" also drops the subclass, Active Job would no longer recognize the keyword
arguments, so the flagging has to go before then.

## Review

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) approved 82fb4eaf7f; its text nits are adopted. It adds what else the
flag changes compared with main, each a return to 8.1: a method without keywords gets an unflagged copy instead of the
same object, a method with `**nil` raises, and keyword arguments cleared to an empty Hash disappear from the splat.

## Not run

The Active Job integration tests against real queue servers, and Solid Queue on MySQL and PostgreSQL.
