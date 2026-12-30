---
id: TSD1
repo: rails/rails
kind: fix
area: "Active Record, deleting through a scoped has_many :through"
reviewer: kamipo
branch: through-scope-delete-in-predicates-7
head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0"
base: main
built_on: "645b605970"
introduced_by: 60825
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/tsd1, bench/upstream/merge_hunt_2026_12_30/probes.tar.xz]
impact: "Unreleased 8.2 regression since 2026-12-25 that deletes data without an error: removing a record through a has_many :through whose scope has an array condition on the join table also deletes its join rows outside that condition. GitLab declares such associations; no app is confirmed to delete through one."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", ran: ["all Active Record tests on sqlite3_mem, Ruby 4.1.0: 11274 runs, 0 failures, 4 errors in SqliteStructureDumpTest and SqliteStructureLoadTest because the sqlite3 program is missing in the orb", "has_many_through_associations_test.rb on PostgreSQL 15 and on trilogy with MariaDB: 244 runs each, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the full suite on PostgreSQL and MySQL on this head", "MySQL itself", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61226
note: "2026-12-30: Thomas approved opening once the code is improved and both reviewers approve again. 35b06f1169 keeps the guard of c37dfa02aa and adds one test for it; the shorter guard of 44b5f929ef and d8b8cd679e deleted a row that main keeps behind an ordered has_one with limits_per_record. 2026-12-30 (coordinator): reproduced on 8-1-stable, main and the fix with a separate script. 2026-12-30: found by checking recent merges against 8-1-stable, not by an app. Six earlier heads were rejected in review: 625a305282 let an array replace an equality on the same column and broke limits_per_record; ad8166ad8a copied every join-table condition and raised for conditions that compare two tables; c3aeb8a4d4 rebuilt the lists from their values, which turned a list on an array column into an equality, and resolved the scope twice; f9cc07414a applied a list before the limit of limits_per_record and deleted another row, and raised for a bare boolean column inside an AND; 9a18f29433 dropped a condition that Ruby compares as equal and left belongs_to and has_one through associations unfixed; d27ff000c9 moved a deletion behind a plain offset to a row the association does not read, and did nothing under limits_per_record_by_default. The fork branch through-scope-delete-only-matching is a broken commit with conflict markers, never use it."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #60825","open PRs naming through_scope_attributes, delete_records, in_lists, equality_node? that change activerecord/lib/active_record/associations/has_many_through_association.rb, activerecord/lib/active_record/relation/where_clause.rb"], hits: ["names through_scope_attributes, changes its file (1 open PRs name it): rails/rails#58594 (PR, open, nicolasva): dependent: :destroy_async on has_many :through destroys target record…","names delete_records, changes its file (2 open PRs name it): rails/rails#57683 (PR, open, williantenfen): Touch has_many :through owner when records removed via delete_all"]}
waived:
  - {reviewer: reviewer, head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", by: Thomas, date: 2026-12-30, reason: "Astra asks for changes in one case that 8-1-stable and main also get wrong. Thomas saw it, accepted it as a known limit and asked to open the PR ('Ja zu allen drei', T-01a19978-214a-7547-8319-0117b72a0dc7)"}
passes:
  - {reviewer: thomas, head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", date: 2026-12-30, verdict: approve, open: "saw Astra's open finding, accepted it as a known limit and asked to open it"}
  - {reviewer: astra, orb: TU-035NiDEXr1RzwxyiTdultl, head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", date: 2026-12-30, verdict: changes, open: "plain-limit case withdrawn after the 8.1 check. New: behind a plain limit or a has_one, two lists on one column or a list on the STI column make it delete another unread row than 8.1 and main, which also delete a wrong one; reproduced. Thomas decides whether to accept it as a known limit"}
  - {reviewer: neon, orb: TU-035NiijNhldpUexLQFxqoH, head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", date: 2026-12-30, verdict: approve, open: "nothing to fix before opening; a belongs_to with a non-unique key, order, limit(1) and limits_per_record_by_default deletes another unread row than main"}
  - {reviewer: astra, orb: TU-035NiDEXr1RzwxyiTdultl, head: "35b06f1169b667062dfce4fb6ab3beb11e0dffe0", date: 2026-12-30, verdict: changes, open: "behind a plain limit the fix can delete an unread row that main keeps; reproduced, but 8-1-stable deletes the same row, so main is the regression. Sent back for reassessment"}
  - {reviewer: neon, orb: TU-035NiijNhldpUexLQFxqoH, head: "d8b8cd679e5877e7e7ded05d0f21e02e215d2673", date: 2026-12-30, verdict: changes, open: "an ordered has_one with limits_per_record and a composite primary key deleted a row main keeps; reproduced, fixed in the next head. Declined: a test for the per-record limit alone, where main's own result is wrong"}
  - {reviewer: astra, orb: TU-035NiDEXr1RzwxyiTdultl, head: "d8b8cd679e5877e7e7ded05d0f21e02e215d2673", date: 2026-12-30, verdict: approve, open: "no blockers; library identical to 44b5f929ef, which it approved; new test right in itself and fails without the guard on SQLite and PostgreSQL; commit message and body accurate"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "625a3052829fd83462f9cc8af29cb7cc9b615f55", date: 2026-12-30, verdict: changes, open: "an array replaced an equality on the same column, and limits_per_record deletions did nothing; reproduced, head dropped"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "625a3052829fd83462f9cc8af29cb7cc9b615f55", date: 2026-12-30, verdict: changes, open: "text only: it misstated why 9ac86916a1 leaves IN out; corrected"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "ad8166ad8a3d0092c27da6925d235fff388bfb35", date: 2026-12-30, verdict: changes, open: "a mixed AND lost its join-table part, cross-table conditions raised, an offset applied twice; reproduced, head dropped"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "ad8166ad8a3d0092c27da6925d235fff388bfb35", date: 2026-12-30, verdict: changes, open: "cross-table conditions raised; reproduced, head dropped"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "c3aeb8a4d4de929689582a436eb42c8adf7d8902", date: 2026-12-30, verdict: changes, open: "a list on an array column became an equality, elements were converted twice, the scope was resolved twice; reproduced, fixed in the next head"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "c3aeb8a4d4de929689582a436eb42c8adf7d8902", date: 2026-12-30, verdict: changes, open: "one more query with disable_joins and a repeated condition on array columns; reproduced, fixed in the next head"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "f9cc07414a2a3618e92371937c69fc144b6aa95e", date: 2026-12-30, verdict: changes, open: "an IN list the join association already has was applied twice, and one README sentence was out of date; reproduced, |= in the next head; its other suggestion, reading node.right once, not taken"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "f9cc07414a2a3618e92371937c69fc144b6aa95e", date: 2026-12-30, verdict: changes, open: "a list applied before a limit or offset deleted another row, and a boolean column inside an AND raised; both reproduced, fixed in the next head"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "9a18f29433cb62f1e3b70d3f72375040b7cbbf26", date: 2026-12-30, verdict: changes, open: "belongs_to and has_one always carry LIMIT 1, so the limit guard left them unfixed; reproduced, fixed in the next head"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "9a18f29433cb62f1e3b70d3f72375040b7cbbf26", date: 2026-12-30, verdict: changes, open: "|= dropped lists that Ruby compares as equal, such as 1 and 1.0, and deleted rows main keeps; SQL literals were asked for equality?; reproduced, fixed in the next head"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "d27ff000c9bf8c6fc6db05a265460353c6ad09ec", date: 2026-12-30, verdict: changes, open: "with a plain offset another row than on 8.1 and main was deleted, and limits_per_record_by_default switched the fix off; both reproduced, fixed in the next head"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "d27ff000c9bf8c6fc6db05a265460353c6ad09ec", date: 2026-12-30, verdict: changes, open: "limits_per_record_by_default switched the fix off for associations without a limit; reproduced, fixed in the next head except for has_one"}
  - {reviewer: astra, orb: TU-035Ne6qsE9IiJsOuoV7Mky, head: "c37dfa02aa31f876300bd23f983134a3a262114b", date: 2026-12-30, verdict: approve, open: "no blockers; would submit it; two README corrections, applied; probes on SQLite and PostgreSQL, no full suite by the reviewer"}
  - {reviewer: neon, orb: TU-035Ne6tYKqu90Ecjvi7brw, head: "c37dfa02aa31f876300bd23f983134a3a262114b", date: 2026-12-30, verdict: approve, open: "no findings; would submit it, and names selecting the join rows by key as the broader design; SQLite only, no full suite by the reviewer"}
---

# Keep join-table `IN` conditions when deleting through `has_many :through`

```ruby
has_many :managers, -> { where(memberships: { role: ["owner", "admin"] }) },
  through: :memberships, source: :user
```

Since #60825, `project.managers.delete(user)` also deletes the user's memberships with other roles. `destroy`, `clear` and assignment do the same.

An `IN` list does not give a new membership a role, so #60825 left it out of the attributes copied from the scope. Deletion used those same attributes to choose which memberships to remove.

Keep the join table's `IN` lists when deleting, alongside the equality conditions. Creating a membership is unchanged. Deletion is unchanged when the join table is also the target's table or the through association has an offset or a per-record limit.

## For Thomas

What breaks: A project can list its managers as "members whose role is owner or admin". If someone is both an owner and a guest, removing them from the managers should delete only the owner row. On main it deletes the guest row too, without an error.

Why: Rails used one list of conditions for two jobs, filling in new join rows and choosing which rows to delete. A recent fix for the first job dropped "one of several values" conditions, so the second job lost them as well.

What changes: Deleting sees the join table's lists again. Unlike 8.1, it keeps several restrictions on one column and applies lists on the STI column. `where.not` is still ignored. Deletion is unchanged for a through association with an offset or a per-record limit, and when the join table is also the target's table. A subquery condition is not restored: main deletes all of the user's rows there, while 8.1 deleted the wrong ones or none.
