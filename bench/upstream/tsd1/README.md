# TSD1: deleting through a scoped `has_many :through` deletes too many join rows

Rails main acf5ef6405, 8-1-stable 90d8c33a0b, merge c1824615c9 and its parent, fix c37dfa02aa and, for
the guard comparison, 35b06f1169 (fork branch `through-scope-delete-in-predicates-7`), 2026-12-30, Ruby 4.1.0. Found by reading recent merges, not by an app.

**Cause:** 9ac86916a1 (rails/rails 60825, merged 2026-12-25) makes `through_scope_attributes` return only equality
conditions, so that `IN` isn't copied to a new join record. `delete_records` used the same method to limit which join
rows it deletes. `where(memberships: { role: %w[owner admin] })` no longer limits them, and the user's `guest` row goes too,
even when it is the user's only one. The PR and its commit messages mention only new join records.

**Fix:** `delete_records` copies the scope's `IN` lists on the join table as predicates, next to the equality conditions. New join records
still get only the equality conditions.

**Rejected versions**, all found in review:

* 625a305282 restored 8.1's single Hash. It keeps one value per column, so an array replaced an equality on the same column and more rows
  were deleted than on main. The subquery of `limits_per_record` became `IS NULL`, so nothing was deleted.
* ad8166ad8a copied every condition on the join table. A condition that compares two tables then raised, a mixed `AND` lost its join-table
  part, and an offset under `limits_per_record` applied twice.
* c3aeb8a4d4 rebuilt each list from its values. `where(memberships: { labels: Set[%w[a], %w[b c]] })` on a PostgreSQL array column then became
  one equality and raised, or deleted another row. It also resolved the scope twice, one more query with `disable_joins: true`
  ([roundtrip.rb](roundtrip.rb), Astra's probe).
* f9cc07414a applied a list before the `LIMIT` and `OFFSET` of `limits_per_record` and deleted another row. It also raised for a boolean column
  inside an `AND`, and repeated a list that the join association already had ([limit_and_boolean.rb](limit_and_boolean.rb), Astra's probe).
* 9a18f29433 merged the lists with `|`, which drops conditions that Ruby compares as equal: of `[1, 2]` and `[1.0, 2.0]` on a string column it
  kept one, and rows that main keeps were deleted ([scoping.rb](scoping.rb), Astra's probe). It also skipped every through association with a
  limit, and `belongs_to` and `has_one` always have one ([through_limits.rb](through_limits.rb)).
* d27ff000c9 skipped the lists only for `limits_per_record?`. Behind a plain `offset` it deleted a row that the association doesn't read, where 8.1
  and main delete the right one, and with `limits_per_record_by_default` it skipped associations without a limit too ([limits.rb](limits.rb), Astra's probe).
* 44b5f929ef and d8b8cd679e asked `limits_own_records?` instead. An ordered `has_one` with `limits_per_record` has no limit in its scope, so
  the list applied, and with a composite primary key a row that main keeps was deleted ([has_one_order.rb](has_one_order.rb), Neon's probe).

**Follow-up by kamipo** (rails/rails 61256, merged 2026-12-30): keeps every condition that is only on the join table, so ranges, `NOT`, `OR` and lists
with `nil` limit the deletion too. [condition_kinds.rb](condition_kinds.rb) shows that 8.1.4.1 ignores them as well, so this is an old bug, not one of our
fix. We had listed most of them under Limits and not followed them up. On 512fef722e against main 1e640f764a, guards.rb gives the same
result in all 28,680 deletions and conditions.rb fixes 21 of 301 cases on SQLite and breaks none. SQL strings and subqueries are still ignored.

## Results

A deletion is wrong when it leaves a join row that the association reads, or deletes one that it doesn't.
[conditions.rb](conditions.rb) (Astra's probe) runs `delete`, `destroy`, `= []`, `_ids = []`, `clear`, `delete_all` and
`destroy_all` for 43 kinds of condition on SQLite and 46 on PostgreSQL 17.

| Wrong deletions | 8.1 | main | fix |
| --- | --- | --- | --- |
| SQLite, 301 cases | 93 | 221 | 42 |
| PostgreSQL, 322 cases | 107 | 235 | 49 |

8.1's count includes 14 for `limits_per_record`, which it doesn't have; its control uses a plain `limit`.
[through_scope_delete.rb](through_scope_delete.rb) compares the parent of the merge too: 0 of 90 rows differ from 8.1 on the
parent and with the fix, 15 on the merge and on main. [Outputs](runs).

35b06f1169, the head to open, has the guard of c37dfa02aa and a test for it.
[guards.rb](guards.rb) then ran 14,340 deletions with `limits_per_record_by_default` off and 14,340 with it on, on Rails main 645b605970:
two users in one project, up to four memberships in every order, ten kinds of through association
([comparison](runs/guards.txt), by [guards_compare.rb](guards_compare.rb)). Against main:

| Guard | Right deletions made wrong | Deletes an unread row that main keeps |
| --- | --- | --- |
| offset or per-record limit (35b06f1169) | 0 | 0 |
| offset or `limits_own_records?` (d8b8cd679e) | 0 | 0 here, but see the rejected versions |
| offset only | 0 | in 1,284 cases |
| none | 790 | in 1,704 cases |

Where 8.1 has the feature, the reference is 8.1, not main: behind a plain `limit(1)` main can delete another unread row than 8.1, and the fix
deletes 8.1's row again ([plain_limit.rb](plain_limit.rb), Astra's probe). `limits_per_record` is new in 8.2, so main is the reference there.

## Limits

* **Behind a plain limit or a `has_one`, two lists on one column or a list on the STI column delete another wrong row.** The association reads
  one row; 8.1 and main delete a guest row, the fix deletes an owner row, and none deletes the row read ([limited_lists.rb](limited_lists.rb),
  Astra's probe). Without a limit the fix is right about the guest row, and 8.1 and main are not.
* A `belongs_to` with a non-unique key, an order, `limit(1)` and `limits_per_record_by_default` deletes another unread row than main
  ([belongs_to_nonunique.rb](belongs_to_nonunique.rb), Neon's probe). Rails expects that key to be unique.
* **A subquery condition still deletes too much.** `where(memberships: { role: Role.select(:name) })` limits nothing on main or with the fix,
  so every join row of the record goes. 8.1 turned it into `IS NULL` and deleted the wrong rows or none.
* `["owner", nil]`, `or`, `where.not`, equality conditions on the STI column and SQL strings limit nothing, as on 8.1 and main. `IN` lists on the
  STI column now do.
* When one table is both join table and target, or the through association has an offset or a per-record limit, deletion doesn't copy the `IN`
  lists, as on main. With `limits_per_record_by_default`, that includes `has_one` through associations
  unless they opt out with `limits_per_record: false`.
* A list that the join association already has, including an STI type list, appears twice in the `DELETE`. Lists that aren't on the STI column
  already did on 8.1.
* A user's only membership was deleted too when it was outside the scope; the fix keeps it.
* GitLab declares such associations ([`owned_or_maintainers_groups`](https://github.com/gitlabhq/gitlabhq/blob/d7b9a6176ab4e279465ba3ee09922cde2b74de47/app/models/user.rb#L241-L244)
  and two more). I found no app confirmed to delete through one.
