# RGW1: rubygems.org's webhook job on Rails main

rubygems.org be334068, fix 2c4cf7a (fork branch `webhook-job-keyword-arguments`), 8-1-stable db792e9640, Rails main
71e53a6a1e, Ruby 4.1.0, 2026-12-29. Found by the [app-suite round](../../../docs/upstream/app-suites.md); the Rails
change is described in [ajk1](../ajk1/README.md).

**Cause:** `NotifyWebHookJob` takes `arguments.last` only when `Hash.ruby2_keywords_hash?` says it is flagged. On main the
last argument is a `Hash` subclass without the flag, so `@kwargs` is nil and the first `fetch` raises.

**Fix:** `@kwargs = arguments.last`. `WebHook#fire` is the only place in the app's code that creates the job,
and it always passes keywords. Other jobs of the app read `arguments.first` the same way.

**Queued jobs:** both Rails versions store the same payload, with the keys under `_aj_ruby2_keywords`, and the fix does not
touch it. [queued_jobs_test.rb](queued_jobs_test.rb), a check that is not part of the fix, runs a stored payload with its
keys in another order and a retry after a 500.

[run.sh](run.sh) runs 8 test files (the job, model, controller, rack-attack, push, deletion and rubygems tests, and the
queued-jobs check), 477 runs:

| | 8-1-stable | Rails main |
| --- | --- | --- |
| before | 0 failures | 23: the 18 of the round, `rack_attack_test.rb:167`, 2 queued-jobs checks, 2 timestamp failures |
| after | 0 failures | 3: the 2 timestamp failures, and `web_hooks_controller_test.rb:107` once |

The two timestamp failures (`web_hook_test.rb:250` and `:298`) are unrelated: main rounds times to microseconds when they
are assigned. `web_hooks_controller_test.rb:107` ran while the orb was overloaded: the job polls until a deadline of 10 ms
in tests, and with that passed before the first request the response is nil. The job, model and controller tests ran three
more times on each Rails version: only the two timestamp failures on main, none on 8-1-stable.

Astra (T-01a2c399-ecb3-74d9-8889-e95fc2e593f6) approved 2c4cf7a. It ran the job's callbacks with payloads written by
either Rails version on both versions, with `poll_delivery` absent, true and false: 9 of 9 work with the fix, and 9 of 9 fail
on main without it.

be7f9aee02 adds a test to `test/jobs/notify_web_hook_job_test.rb`: the job is built with a plain Hash, which carries no flag
on either Rails version. No real caller does that on 8.1, so nothing closer to one fails there. The file on Ruby 4.1.0:

| | 8-1-stable | Rails main |
| --- | --- | --- |
| before the fix | 1 error, the new test | 7 errors, all tests |
| after | 0 | 0 |

RuboCop with the versions of the app's lockfile has no offenses in the job and the test.
