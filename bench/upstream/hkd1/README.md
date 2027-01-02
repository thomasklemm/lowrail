# HKD1: a schema load that declares attributes can block an STI hierarchy

On Rails main `93b40e3e7a`, a model whose `load_schema!` calls `attribute` blocks for good when several threads use it and a
subclass for the first time. Nothing has to fail. **It is held and no fix is built:** Rails never does this itself, the
one published gem we found that does has no public users we could find, and a complete fix needs a new lock order.
Ruby 4.1.0, PostgreSQL 17.

## Who does it

`load_schema!` is a private method without documentation.

* **Rails: nobody.** `counter_cache.rb`, `encryptable_record.rb` and `inheritance.rb` override it. They set a class
  attribute, add length validations and define `new`. None of them resets a schema. `attribute`, `enum`, `encrypts`,
  `serialize` and `normalizes` run in the class body. Without a hook, no tree blocked.
* **Gems and apps that override it without a reset** (read, not run, unless noted): torque-postgresql and
  validates_by_schema add validations, ruby_llm and GitLab check columns, uuidable includes a module, OpenProject and
  ManageIQ replace it for models without a table. Fizzy uses another method now. A hook that only validates didn't block.
* **active_record_normalizers** calls `normalizes` in `load_schema!`, for every model in its README's set-up. It is on GitHub
  only, with 0 stars, and code search finds its name in no other repository.
* **Old or tiny code:** superstore and joruri-cms-2017 (2019) call `define_attribute` there. Superstore uses a method that
  Rails main no longer has. We ran neither.

GitHub's code search returns at most 100 files per query and most hits are copies of Rails, so private or missed code is
possible. torque-postgresql also sets its table name on first use, which can reset the model; that didn't block on
8.1.4.1. Its current version doesn't load on main (`FrozenError`), and a model that imitates it didn't block there.

## How often

Nine threads, first use of `User`, `Admin < User` and `Customer < User`. The hook declares one attribute once, before
`super` (`first_use.rb once sti`):

| | Result |
| --- | --- |
| 8.1.4.1 | 1500 models, and 800 with queries: no block |
| `7c942fbab8`, before the merge of 59530 | blocked at the 1st, 3rd, 4th and 7th model |
| main | blocked at the 1st model in 6 of 6 runs |
| main with SLD1 | blocked at the 1st model |
| main, a model without subclasses | 100 models, and 200 with queries: no block |

With active_record_normalizers itself (`gems.rb`), main blocked at the 1st model in 3 of 3 runs, and 8.1.4.1 not in 100.

A hook that calls `attribute` after `super` also blocks main at the 1st model. On 8.1.4.1 every use of such a model raises
`NoMethodError`, so only the form before `super` can exist in working code.

## Since when

Not in any release. A bisect over first parents (`runs/bisect.txt`, 60 models per step) ends at `a757a27584`, the merge of
rails/rails 58437 on 2026-08-19, which moved the schema into a context. There are two cycles:

* **The model's monitor and `GeneratedAttributeMethods::LOCK`.** `attribute` takes the lock while the load holds the
  monitor. `define_attribute_methods` takes the lock and then loads the schema. 8.1.4.1 doesn't take the lock in
  `attribute`; `e877f4b3e5` (2026-08-11) added it. That commit alone didn't block in 200 models.
* **The monitors of the parent and a subclass**, as in [SLD1](../sld1/README.md). `attribute` resets the subclasses while the
  parent's monitor is held. This came with 59530, and main blocks there (`runs/first_use.txt`).

## Why no fix

SLD1 could defer these resets too, with three changed lines (`defer-all.patch`, a probe, not reviewed). With it, 900 models
with `new` and 200 with queries finished. But the first cycle stays: when threads call `define_attribute_methods` before
the schema is loaded, it blocks at the 1st model, also without subclasses (`runs/define.txt`). Ending that needs one order for
the lock and the monitors, as for [SGM1](../sgm1/README.md).

It should move again if a used gem or an app does this, or if rails/rails 46205 (open, callbacks after the schema load) is
merged, because it would invite such code.

## Also seen: endless recursion

A hook that calls `attribute` before `super` without a guard works on 8.1.4.1 and raises `SystemStackError` on main, with one
thread and no subclass (`recursion.rb`). It has the same origin: `6cacb8505d` is right and `a757a27584` isn't. The same
people could hit it, so it is part of this item.

## Run

`run.sh SCRIPT ARGS` runs a script on several trees and has this orb's paths in it. The scripts need a PostgreSQL database
`hooks_race`. `gems.rb` expects clones of both gems in `~/src` (`f744d01` and `454fa35`). In `runs/`, `rails` is main,
`rails-dl2` main with SLD1 and `rails-proto` the probe. With torque-postgresql, the subclasses asked for a relation
`crm.crm`, so those runs only say something about the parent.
