# DRV7: Windows Ractor exit, 2026-12-19

Ruby 4.0.10 on Windows can deadlock at the GC barrier while the two Ractors sleep.
The child hangs without the test helper. Leave the test and its deadline alone.
The [main job](https://github.com/sparklemotion/sqlite3-ruby/actions/runs/49750947599/job/153273942851)
and [DRV2 job](https://github.com/sparklemotion/sqlite3-ruby/actions/runs/50476585436/job/155751907347)
both failed on Ruby 4.0.10 x64-mingw-ucrt with precompiled SQLite 3.55.0.

[The test](https://github.com/sparklemotion/sqlite3-ruby/blob/ab955107e4536fcbd5841a8d9058eeeffe474c8a/test/test_integration_ractor.rb#L173-L188)
came in with [229cc8d](https://github.com/sparklemotion/sqlite3-ruby/commit/229cc8dbdeca8441e285580ef5413cd126a9492b)
to catch deadlocks while unwinding callbacks. Two Ractors each open a private in-memory database.
Each `SELECT 1` enters `db.trace`, sends `:started` and sleeps indefinitely. Main receives twice and prints `exiting`.
The [helper](https://github.com/sparklemotion/sqlite3-ruby/blob/ab955107e4536fcbd5841a8d9058eeeffe474c8a/test/test_integration_ractor.rb#L211-L229)
waits for the process before checking output. On timeout it kills the child and fails. Open3 closes the pipes
in `ensure` while the two readers can still be in `read`. Those errors follow the timeout.

## Reproduction

Ruby 4.0.10 throughout. Each trial starts a fresh process. Counts are timeouts / attempts, not estimates
of the suite failure rate. The repeat driver stops at the third failure. Jobs report observations and can finish
green with timed-out children. The [archive](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/drv7/raw.tar.gz) contains the drivers, workflow snapshots by scratch SHA,
upstream failure excerpts and trial logs. The scratch commits changed no upstream test or extension source.

| Environment | Original | Controls |
| --- | ---: | --- |
| Linux, eight workers on four CPUs, 125 trials each, main | 0/1,000 system SQLite 3.46.1, 0/1,000 packaged 3.55.0 | File output with progress markers: 0/350 with SQLite, 0/350 Ruby only |
| [Windows source build](https://github.com/thomasklemm/sqlite3-ruby/actions/runs/50480177051), main, packaged 3.55.0 | 0/350 | File output with progress markers: 0/350 with SQLite, 0/350 Ruby only |
| [Windows precompiled](https://github.com/thomasklemm/sqlite3-ruby/actions/runs/50480786130), DRV2 artifact 17305586663 | 3/16 | Instrumented child with different load path and file output: 0/1,200 with SQLite, 0/1,200 Ruby only |
| [Same artifact and child command](https://github.com/thomasklemm/sqlite3-ruby/actions/runs/50481338228), diagnostics after timeout | 3/7 | Regular files instead of pipes 3/9, Ruby only 0/600, GC disabled before Ractor creation 0/600 |
| [Native stacks](https://github.com/thomasklemm/sqlite3-ruby/actions/runs/50481769484), same artifact | 3/15 | Regular files 3/35, Ruby only with `GC.start` after both receives 3/3 (Linux 0/100) |

The main workflow no longer listed artifacts. The replay verified the DRV2 artifact digest against the failing job.
The precompiled runs use the main test with the DRV2 gem. The source and precompiled runs also differ in load
path and runner, so these results do not isolate a build effect. The first debugger invocation split multi-word
commands on Windows and captured thread states only.

## All nine native dumps show the same wait

In `bt-original.log` and `bt-file.log`, both workers reached `rb_thread_sleep_forever` inside SQLite callbacks.
They already sent both messages. Main is still executing Ruby, waiting in `rb_ractor_sched_barrier_start` via
`rb_vm_cond_wait` during allocation. It has not reached VM shutdown. The debugger uses exported DLL symbols,
so the labels for intervening private functions are approximate. In `bt-ruby_gc.log` the child never loads SQLite:

```ruby
2.times { Ractor.new { Ractor.main.send(:started); sleep } }
2.times { Ractor.receive }
GC.start
print "exiting"
```

This produces the same barrier wait. The helper's failure message quotes the original heredoc even for controls;
`fd9d8e6-stacks.rb` changes the command at `popen3`, after the helper builds it. Earlier controls used `stacks.rb`.

This matches [Ruby Bug #21537](https://bugs.ruby-lang.org/issues/21537#note-3). In the 4.0.10 release source,
`thread_win32.c:341` releases the scheduler mutex for native sleep without counting that Ractor as blocked.
`ractor.c:814` sets a barrier interrupt flag without waking the sleeper. `thread_win32.c:932` waits for all
Ractors to count as blocked, but an indefinite sleep cannot check the flag. The tracker reports a scheduler
rewrite on master, outside 4.0.x. We did not test that rewrite. Disabling GC would mask the runtime bug.
