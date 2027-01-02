# ECL1: length limit of encrypted columns

`encrypts` adds a length validation from the column's limit each time a class loads its schema, but never removes the
previous one, and subclasses inherit their parent's. So base mostly **rejects valid values**: after a migration widens
the column or makes it text, and in a subclass whose own table has a larger column. Simple Form 5.4.1 then also renders
the wrong `maxlength`. The repeated message is the lesser effect.

Base can also let a value through that is too long: on the first `valid?` of a record that got its value before the
column was narrowed. Rails 8.1.4.1 does the same in all of this. On main only, it also happens when a reset in another
thread overlaps a load (see the separate lead).

Base is Rails `2146679f8f`, the fix is `cca7adef77`, Ruby 4.1.0, SQLite in memory unless noted.

## Results

| Case | Base | Fix |
| --- | --- | --- |
| 300 characters after widening 255 to 510 | rejected, maximum 255 | valid |
| 300 characters after changing to text | rejected, maximum 255 | valid |
| 300 characters, subclass with its own table (limit 1000) | rejected, maximum 255 | valid |
| 256 characters, third class of an STI chain (limit 255) | 3 errors | 1 error |
| the same after two reloads | 6 errors | 1 error |
| `User.clear_validators!` after both classes loaded, then a reload | 3 errors in the subclass | 1 error |
| 200 characters assigned, then narrowed to 50: `valid?` twice | `true`, `false` | `false`, `false` |
| narrowed to 255 by another thread during a load, 300 characters | valid | rejected |

`runs/` has the output of each script per version: `matrix` (27 situations, parent or child loaded first),
`held` (values assigned before the migration), `copy3` (`dup` and `clone` of a class), `overlap7`, `reset_race` and
`interleave` (threads), `min-versions` (the test file on the oldest supported databases and Ruby), `no_limit` (a model with its own `validate` class method). `simple_form.rb` prints the
`maxlength` and has no kept output.

`runs/cost.txt`: `valid?` with one encrypted attribute took 6.8 µs on base and 7.1 to 7.2 µs on the fix; with six, 18.7
to 18.8 and 16.1 µs. Both allocate 4 and 9 objects. Two runs each, wall time, so no claim upstream.

## Design

Loading the schema replaces the automatic validators in `_validators`, where `validators_on` reads them, and keeps the
declared ones. The class stores its automatic validators together with the schema context they were built from. One
callback per class runs them while that context is current and otherwise builds them from the current columns, since a
record can be older than a reset.

Each class registers its own callback, also in the subclasses that exist already. That is the case the forms of
2026-12-30 missed: `User.clear_validators!` in the parent removes the parent's callback from every subclass.

Forms that were tried and dropped:

* skipping the check when `instance_of?` doesn't match, and one callback shared by all classes: both lose the
  subclass's check after `clear_validators!`;
* a `class_attribute` with the list: wrong for copied classes;
* building the validators on every `valid?`: about 40% slower in a microbenchmark;
* clearing the stored list before or after `super` in the reset: each leaves a window for another thread.

## Differences that remain

* `skip_callback` with an automatic validator raises `ArgumentError`, because it is no longer a callback. In the PR text.
* After a load, `validators_on` lists the column's limit after the declared ones. In the PR text.
* A `dup` or `clone` of a class can list the original's limit until it loads its own schema. Its check is right.
* `encrypted_attributes = nil` in a subclass, or an override of the private `validate_column_size` that still calls
  `validates_length_of`, raises `NoMethodError`.
* An override of `validate_column_size` that changes the table during the load can store the wrong limit.

`recursive-reset-test.patch` is a test for a parent's reset that overlaps a check in a subclass. The fix passes
`overlap7.rb`, which covers the same case, but the suite has no test for it. Adding it makes a new head.

## Separate lead

When a reset in another thread overlaps a load, main can skip the schema hooks of the next load. In `reset_race` the
column then has 255 and `validators_on` still lists 510, also with this fix, although its check is right. This is an
unreleased 8.2 regression: 8.1.4.1 and `7c942fbab8` give the right limits, and the merge of rails/rails 59530
(`7023f49426`, 2026-11-09) is the first that doesn't (`runs/reset_race-bisect.txt`, two runs each). The likely cause,
not proven, is that `reload_schema_from_cache` sets `@schema_hooks_loaded = false` outside the monitor. The script makes
the load slow with its own `inheritance_column`; we haven't seen it in an app. It isn't part of this fix.

## Run

From an empty directory, because `probe.rb` writes a database file there:

```sh
export RAILS_DIR=/path/to/rails BUNDLE_GEMFILE=/path/to/rails/Gemfile
bundle exec ruby -I$RAILS_DIR/activesupport/lib -I$RAILS_DIR/activemodel/lib -I$RAILS_DIR/activerecord/lib matrix.rb
```

For 8.1, use a bundle with `activerecord 8.1.4.1` and run the script without `RAILS_DIR` and `-I`.
