# GRO1: updating a record with a readonly generated column raises

Rails main c79dafb115, 8-1-stable 90d8c33a0b, fix cb57b0504f (fork branch
`refresh-readonly-generated-columns-2`), 2026-12-30,
Ruby 4.1.0, PostgreSQL 17. Astra found it while reviewing TGC1.

**What breaks:** a model marks a stored generated column with `attr_readonly`. On main, `update`, `save` and `touch` of an existing
record raise `ActiveRecord::ReadonlyAttributeError` and roll back. On 8.1 they work. It needs PostgreSQL and
`raise_on_assign_to_attr_readonly`, which is on with `load_defaults 7.1` or later.

**Cause:** since rails/rails 48628 (merged 2026-05-14), an `UPDATE` returns the generated columns and writes them to the record with
`_write_attribute`, which refuses readonly attributes. rails/rails 59743 (2026-12-19) extended that to models with a lock column.

**Fix:** write the returned values with `@attributes.write_from_user`, which is what `_write_attribute` does after its check. `touch` sets
unsaved changes aside and puts them back, and needs the same: after a rolled back `update` it raised there.

**Rejected version:** 4c8ccd95cf changed only the first place. Astra showed that `touch` could still raise.

**Reviews:** Astra and Neon approve cb57b0504f.

**Also changed, on every database:** `touch` no longer raises when an ordinary readonly attribute was changed in place (`record.code << "!"`).
8.1 and main raise with the setting on, though `save` doesn't. The change stays unsaved in the record and never reaches the database
([output](../tgc1/runs/generated_more.txt)).

**Who hits it:** [dataCycle-CORE](https://github.com/datacycle-engine/dataCycle-CORE) has `attr_readonly :occurrences` in its `Schedule`
model, its migrations create `occurrences` as `GENERATED ALWAYS ... STORED`, and it runs 8.1.4.1 with `load_defaults 8.1`. This comes from
reading its code; I didn't run the app.

[readonly_generated.rb](readonly_generated.rb) creates, updates, touches and assigns, with and without a lock column and the setting. Main
raises for `update` and `touch` with the setting on. The fix raises only for the assignment, as 8.1 does. [Outputs](runs).

```bash
DBNAME=some_empty_database ruby -I PATH_TO_RAILS/activerecord/lib ... readonly_generated.rb
```
