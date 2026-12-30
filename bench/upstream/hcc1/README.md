# HCC1: removing records from a new owner's counted `has_many` raises

Rails main acf5ef6405, 8-1-stable 90d8c33a0b, the parent of the merge ab0ef883fa, and fix 774bc87b3b (fork branch
`has-many-counter-cache-empty-counter`), 2026-12-30, Ruby 4.1.0, SQLite. Found by probing recent merges, not by an app.

**Cause:** rails/rails 60877 (merged 2026-12-26) reads a new owner's `has_many :through` from the records built on the
join association. `post.tags = [b]` after `post.taggings.build(tag: a)` therefore now removes the built join record.
That calls `update_counter`, which calls `owner.increment!`, and `increment!` raises "cannot update a new record". Before,
nothing was removed: the save kept both join rows, so the assignment didn't replace the built one.

**Fix:** `update_counter` skips a zero difference when the owner is new and its counter is still zero.

**Rejected versions**, both found in review:

* 727cef7935 skipped every new owner. `Post.new(id: post.id).tags.delete(tag)` then deleted the join row and left the post's
  count too high. Main raises there and rolls back, and so does the fix ([assigned_id.rb](assigned_id.rb)).
* 810f6a7155 skipped every zero difference. A polymorphic counter without an inverse, with `partial_inserts = false`, then saved a
  count of 1 with no rows ([provisional_count.rb](provisional_count.rb)). It also changed `lock_version` for saved owners.

## Results

Rows that raise "cannot update a new record". In every other row, main and the fix print the same.

| Probe | Cases | 8.1 | parent | main | fix |
| --- | --- | --- | --- | --- | --- |
| [through_assign.rb](through_assign.rb): `has_many :through` | 384 | 72 | 72 | 96 | 0 |
| [hm_plain_new.rb](hm_plain_new.rb): plain `has_many` | 120 | 41 | 41 | 41 | 24 |
| [declaring_side.rb](declaring_side.rb): which side declares the counter | 81 | 32 | 32 | 32 | 9 |

**The regression is the 24 new rows** in the first line: `=`, `= []` and `_ids=` after building join records, on an owner
that the join model counts. The other raises (`delete`, `clear`, `delete_all`, replacing an assigned record) are older;
the fix covers those whose count is still zero. The 33 that remain hold a count in memory or destroy saved records. [Outputs](runs).

## Limits

* Without an inverse, assigning records can raise a new owner's count in memory before the save. `clear` still raises while that count isn't
  zero, as on 8.1. `post.taggings << tagging; post.tags = [b]` can still raise too, though 8.1 accepted it.
* When only the `has_many` declares `counter_cache:`, the assignment probes save a new owner with a count of 0, on 8.1
  and main too (with partial inserts, the default).
* No app or gem is confirmed to hit this. These join models count a possible owner: spree/spree `ProductCategory`,
  baizhiheizi/quill, Codeminer42/cm42-central, SUSE/hackweek.
