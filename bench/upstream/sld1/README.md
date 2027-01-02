# SLD1: a failed schema load can block an STI hierarchy for good

On Rails main `c975c8e124`, two threads that use a model and its STI subclass for the first time can block each other when
the model's schema load fails. **They stay blocked after the database works again**, and so does every later request that
needs one of these schemas. The fix is `e0cc2ada8f`. Ruby 4.1.0, PostgreSQL 17, MariaDB 11.8.

Nothing is held or slowed down in Rails; for the full pool, 4 threads hold a connection for a 60 ms query. Eight threads call `User.new` or `Admin.new` (12 for the full
pool); each model is new:

| | 8.1.4.1, before 59530, `b5200ac8f2` | main | fix |
| --- | --- | --- | --- |
| PostgreSQL refuses connections for up to 40 ms (`outage.rb refused`) | 150 models each, none | blocked at the 1st | 400, none |
| 2 connections for 12 threads (`outage.rb pool`) | 150 models each, none | blocked at the 1st | 250, none |
| an enum whose column is missing, PostgreSQL and MariaDB (`failed_load.rb enum`) | 300 models each, none | blocked at the 1st | 2000 each, none |
| the table is missing (`failed_load.rb missing_table`) | 300 models each, none | 300, none | 1000, none |
| refused connections, 2 threads | not run | blocked at the 10th to 99th in 5 of 5 runs | 600, none |
| refused connections, 5 threads | not run | blocked at the 1st in 5 of 5 runs | not run |

MariaDB ran only on `b5200ac8f2`, the merge of 59530, main, SHR1 and the fix. After a block, a plain query works and a new
`User.new` is still stuck after 5 s (`runs/outage.txt`). After the missing column was added it is stuck as well. The main
runs are from `6a14d2b4bb`; `c975c8e124` didn't change `model_schema.rb`.

## Who can hit it

A threaded process that uses an STI parent and a subclass for the first time while loads of the parent fail. In
production, Rails defines the attribute methods at boot only if `check_schema_cache_dump_version` is off and the table is
in a schema cache dump; otherwise the first requests or jobs load the schemas. We haven't reproduced it in an app.

## Cause

`runs/stacks.txt` has both stacks:

* The load of `User` fails. Its `rescue` calls `reload_schema_from_cache` inside `User`'s monitor, which descends and waits
  for `Admin`'s monitor.
* The load of `Admin` holds `Admin`'s monitor and waits for `User`'s, to get the primary key.

`b5200ac8f2` made the reset take the monitor. `07b4703527`, the next commit to these files in rails/rails 59530, made the
subclass load its base class under its own monitor, and is the first that blocks. Later the layout of the attributes added
a second way up, through `superclass.attributes_builder`. The discussion of 59530 doesn't mention it, and no open PR or
issue does.

## Forms that were dropped

* **One monitor for an STI hierarchy** (`29fc000ab9`). It fixes the scripts above. But a subclass then holds its parent's
  monitor while it waits for a connection, so a thread that holds the only connection and uses the parent makes the
  subclass time out (`pool.rb`). Siblings that load through another model or the lock of the generated methods can block
  each other (`locks.rb`). Main does neither. Both were found by Astra. It would also have undone 59643 for subclasses
  (`runs/fork.txt`).
* **`reload_schema_from_cache(false)` in the `rescue`.** A subclass that a hook of the parent loaded keeps the schema of the
  failed load (`reentrant.rb`, by Astra).
* **Reset the subclasses right after the monitor is released.** Two subclasses whose parent fails for both hold their own
  monitors and wait for each other (`siblings.rb`, `runs/siblings.txt`, tree `rails-now`). `siblings.rb` sets
  an explicit primary key on the parent, but the deadlock doesn't need one (`cycles.rb siblings_fail_in_a_row`, by Opus,
  `runs/siblings_in_a_row.txt`).
* **The list of failed models in `ActiveSupport::IsolatedExecutionState`** (`22be94b2d9`). By default it belongs to the
  thread, while a monitor belongs to a fiber. When another fiber's load ended first, the subclass was never reset (`iso.rb`,
  found by Astra and Opus). That head also called the reset without `send`, so a private override raised `NoMethodError`
  instead of the load's error.

One difference from main remains: a hook that rescues another model's failed load and then reads the subclass sees its old
columns until the hook's own load ends. Then the subclass is reset. We know of no such hook.

## Left open: a hook that calls `attribute`

A parent whose `load_schema!` declares attributes can block against a subclass's load without any failure, because
`attribute` resets the subclasses while the parent's monitor is held. With nine ordinary threads (`hook_first_use.rb hook
60`), main, `b5200ac8f2` and the fix blocked at the 1st model. The two trees from before 59530 blocked at the 3rd to 56th in two
runs each, at other locks; the second runs are in `runs/hook_first_use.txt`. So it is older than 59530, but easier to hit since. 8.1.4.1 wasn't run. Found by Opus; it
needs its own item.

## Other changes

It merges with SHR1 without conflicts, and the scripts and `schema_loading_test.rb` pass on both together. SHR1 alone
blocks like main. Open rails/rails 59643 (forks during a load) conflicts in two adjacent lines; with both kept, its fork
case works for the parent and the subclass.

## Checks

On `e0cc2ada8f`: the full sqlite3, sqlite3:ractor, mysql2 (MariaDB) and postgresql suites pass. MariaDB ran with
`innodb_snapshot_isolation=OFF`. With its default, tests of concurrent transactions fail with "Record has changed since
last read", and the suite stops. We didn't run main with the default. Opus ran 29 staged orderings: the fix blocks in two,
which both need a hook that calls `attribute`, and main blocks in both too. `runs/dropped-forms.txt` and `runs/iso.txt` have
the outputs for the dropped forms; `rails-dl` is `29fc000ab9` and `rails-dl2-old` is `22be94b2d9`.

## Run

`run.sh` runs a script on several trees and has the paths of the orb in it. The PostgreSQL scripts need a database
`hooks_race`, and `outage.rb` may change whether it accepts connections. `MODE=base|head|defer|local` picks the form for
Astra's scripts through `variant.rb`, which reads main's file from Git.
