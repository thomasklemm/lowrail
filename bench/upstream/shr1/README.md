# SHR1: stale model state after a concurrent reset

On Rails main `003a7d3349`, a model that one thread resets while another thread loads its schema can keep state from the
old columns until the next reset. After a `type` column was added, `User.new(type: "Admin")` can return a `User`, and
**saving it skips `Admin`'s validations**. The fix is `c91453b47f`. Ruby 4.1.0, PostgreSQL 17.

`points.rb` places the change and the reset at three points of a load, 10 tries each. Main is wrong at each of them: the
class at two, `attribute_names` at all three. Rails 8.1.4.1, the commit before the merge of rails/rails 59530 and the fix
are always right.

With ordinary threads, four threads use the model while the main thread resets it, changes a column in a transaction and
resets it again. Nothing is slowed down; the threads sleep up to 2 ms between uses:

| | 8.1.4.1 | before 59530 | main | fix |
| --- | --- | --- | --- | --- |
| `type` and an index added, 200 trials (`sti.rb`): wrong class, saved | 0 | 0 | 164 | 0 |
| the model still has all old columns | 194 | 196 | 23 | 29 |
| a column dropped and an index added, 3 runs of 300 (`dropped_column.rb`): every `User.new` raises | 0, 0, 0 | 0, 0, 0 | 0, 4, 3 | 0, 0, 0 |
| the model still has all old columns | 247, 264, 267 | 236, 238, 247 | 61, 73, 79 | 73, 67, 77 |

The model with all old columns is another race, which this fix doesn't touch: probably a load that read the old columns
stores them in the schema cache after the reset cleared it. That cause isn't tested. Those trials can't show the faults
in the other rows. With its old columns, `User.new(type: "Admin")` raises `UnknownAttributeError` on 8.1.4.1, as both
reviewers saw.

## Who can hit it

A threaded process that changes a column itself and resets the model **before and after** the change within a few
milliseconds. With one reset, `sti.rb` got the wrong class in 0 of 200 trials on main; `points.rb`
forces it with one reset during the first load. Apps that change columns at runtime exist: Zammad and Fat Free CRM do it for custom fields, each with
one reset per change. We haven't reproduced it in an app. A migration in its own process isn't affected.

## Cause

`reload_schema_from_cache` cleared three things and then waited for the model's monitor to clear the schema context. They
could be set again during the wait:

* the load sets `@schema_hooks_loaded`, so the next load skips the `load_schema!` hooks;
* the load defines the optimized `new`, which ignores the type;
* a reader sets `@attribute_names`.

The wait came with `b5200ac8f2` in 59530. `deterministic.rb` is right at its parent and wrong from that commit until the fix. On
8.1.4.1 it prints one hook call, because the change finishes before the columns are read there, so that row doesn't
compare. The
flag is older (`ae739c3854`), and a reset that finished during the hooks could already lose it then (found by Opus). The
discussion of 59530 doesn't mention this, and no open PR names the flag. Open 59643 (forks during a load) changes
`load_schema_context` in the same file, which this fix doesn't touch, and says it leaves the hooks alone.

## Forms that were dropped

* **Checking the context again after the hooks.** It doesn't help, because the reset is still waiting and the context is
  still current. A hook that calls `attribute` ran 380 times for five uses of the model. With the fix it runs once
  (`reentrant.rb`).
* **Clearing `@attribute_names` under the monitor only** (`ba96a90002`). A reader that waited for the load behind the
  reset still stores the old names afterwards.
* **Holding the monitor in `attribute_names`** (`1583e95bda`). This can deadlock, as Astra and Opus found independently. A
  hook that calls `attribute` holds the monitor and waits for the lock of the generated methods, while `new` in another
  thread holds that lock and waits for the monitor. `hook_deadlock.rb` shows it with ordinary threads
  (`runs/hook_deadlock.txt`).
* **Storing the names with the attributes of the context.** `attribute_names` took about 165 instead of 40 ns, and a
  missing table behaved differently.
* **A new cell per reset, shared by copies** (`bbcc6604f0`). `User.dup` and `User` overwrote each other's names.

In the fix, each reset replaces the cell that holds the names, and a copied class gets its own. `attribute_names` takes
55 instead of 40 ns, with no allocations (`runs/cost.txt`, measured by Opus). A reset
took 12.6 instead of 10 µs there, in one run. The 165 ns and the 380 hook runs above have no
kept run.

One difference remains: `attribute_names` in an `inherited` hook before `super` raises `NoMethodError` where main returned
`[]`. That needs a class that defines `abstract_class?` as a method, or `table_name` as a method for a missing table. All
other models raise there on main too. We found no caller.

## Skipped hooks

`natural.rb` counts skipped hooks, 200 trials each, hooks skipped / `validators_on` without the new limit:

| | 8.1.4.1 | before 59530 | 59530 | main | fix |
| --- | --- | --- | --- | --- | --- |
| two changes, each with a reset | – / 0 | 0 / 0 | 193 / 0 | 192 / 38 | 0 / 0 |
| a reset before and after one change | – / 0 | 0 / 0 | 147 / 1 | 146 / 33 | 0 / 0 |
| one change, one reset | – / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |

It can't count them on 8.1, and the second number can't see a model that has all old columns. In `runs/natural-50.txt`
the first use of a model during the change skipped them in 1 of 50 trials with one reset.

`shortened.rb` shortens an encrypted column from 510 to 255 between two resets and validates 300 characters. Accepted in
two runs of 300 trials:

| | 8.1.4.1 | main | fix |
| --- | --- | --- | --- |
| the model has the new column | 0, 0 | 275, 280 | 0, 0 |
| the model still has the old columns | 284, 246 | 11, 5 | 4, 8 |

After a column got longer, main rejects valid values even when the hooks run, because the old validation is never
removed (ECL1). With ECL1 the check is right either way, and only `validators_on` keeps the old limit.

Counter caches lose nothing when the hooks are skipped. torque-postgresql, ruby_llm and GitLab override the hook as well;
we read their code and didn't run it.

## Left out: generated attribute methods

The reader of a dropped column still existed afterwards in 106, 107 and 95 of 300 trials on main, 108, 113 and 113 with
the fix and none on 8.1.4.1. When Opus placed the reset between the layout of the attributes and the generation of their
methods, a reader returned the value of another column, on main and with an earlier form of the fix. Neither of us saw a
wrong value with ordinary threads. `define_attribute_methods` takes its own lock before the monitor, so a fix needs more
than moving a line.

## Run

The PostgreSQL scripts need a database `hooks_race`:

```sh
DB=postgresql BUNDLE_GEMFILE=$RAILS/Gemfile bundle exec ruby -I$RAILS/activesupport/lib -I$RAILS/activemodel/lib \
  -I$RAILS/activerecord/lib sti.rb 200
```

`dropped_column.rb` needs `USE=names`, and `ONE_RESET=1 sti.rb` leaves out the first reset.
