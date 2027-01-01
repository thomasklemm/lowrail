---
id: DJO2
repo: rails/rails
kind: fix
area: "Active Record, disable_joins"
reviewer:
branch: find-with-ordered-disable-joins
head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526"
base: main
built_on: "903bb50d2aea9482a1b3c732b74cba87f933a1e9"
introduced_by: de6b4efa3e
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "Released behaviour, 8.1 too: find, find_by, take and last raise on a disable_joins association through an ordered association."
rank: 3
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; a CHANGELOG entry for a bug that a release has"
ci: {head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", ran: ["bundle exec rake test:sqlite3 in activerecord, Ruby 4.1.0, together with DJO1 at e94be4d50e: 11726 runs, 0 failures, 4 errors, all SqliteStructure (no sqlite3 program in the orb)", "before the CHANGELOG rebase, the has_many disable_joins test file on PostgreSQL 15: 45 runs, 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix", "the full PostgreSQL suite and MySQL"]}
state: ready
pr: 61301
note: "2026-12-31 (CHANGELOG rebase): rebuilt on main 903bb50d2a from ee08fdf0a1 with script/pr-queue rebase; code diff identical, CHANGELOG entry on top of the base's; messages, authors and author dates kept, committer Thomas, no trailers. Force-pushed with a lease on ee08fdf0a1. 2026-12-31: found by comparing 98 calls with the joined association; 40 differed, on 8.1 and main alike. A wide fix that turns limit into a relation was built four times and dropped (djo2-limit-as-relation.patch, not to be opened): ordering in SQL made first 26 times slower at 5,000 through records, and picking primary keys in Ruby made where(id: 1).merge(author.comments.limit(2)).delete_all delete excluded rows and gave wrong results for limits on groups and distinct values. This fix keeps limit an Array. Left as they are: find_each and in_batches raise; offset, second and reverse_order use the wrong order. ids and pluck are DJO3. Accepted: last after an in-place limit!, offset! or merge! on the association itself now follows that limit, where 8.1 and the joined association read the whole association (nodoc methods, no Rails caller found); a scope whose last raised and was rescued stays loaded, as first does; a repeated take(n) on one association runs its query again. Only CHANGELOG.md conflicts with MNY1. Thomas agreed on 2026-12-31 to open it in the next free slot."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #41937","open PRs naming last, take, sorted_in_memory?, find_take that change activerecord/CHANGELOG.md, activerecord/lib/active_record/associations/collection_proxy.rb, activerecord/lib/active_record/disable_joins_association_relation.rb"], hits: ["names last, changes its file (133 open PRs name it): rails/rails#55860 (PR, open, n-studio): Add asc_nulls_first and desc_nulls_last to order","names last, changes its file (133 open PRs name it): rails/rails#60029 (PR, open, paracycle): Add `ActiveRecord::Base#transaction_changes`","names last, changes its file (133 open PRs name it): rails/rails#49675 (PR, open, seanpdoyle): Migrate `ActiveRecord::AttributeAssignment` support for multiparameter attributes to Active Model","names last, changes its file (133 open PRs name it): rails/rails#60922 (PR, open, yorzi): Preserve missing attributes in Active Record cache dumps","names last, changes its file (133 open PRs name it): rails/rails#50011 (PR, open, bdurand): Aggregate saved changes for all updates inside of a transaction","names last, changes its file (133 open PRs name it): rails/rails#59801 (PR, open, b84330808): Don't join a transaction another thread has open on a shared connection","names last, changes its file (133 open PRs name it): rails/rails#44236 (PR, open, khasinski): Warn when a record is loaded with an ambiguous primary key","names last, changes its file (133 open PRs name it): rails/rails#61272 (PR, open, DaniG2k): Resolve attribute aliases consistently in `InsertAll`","names last, changes its file (133 open PRs name it): rails/rails#60447 (PR, open, gmcgibbon): Avoid quadratic merge when loading a collection association","names last, changes its file (133 open PRs name it): rails/rails#56319 (PR, open, drymar): Fix preload for scoped has_one associations with LIMIT","names last, changes its file (133 open PRs name it): rails/rails#60385 (PR, open, gmcgibbon): Fix SQLite index introspection for table names with special characters","names last, changes its file (133 open PRs name it): rails/rails#59031 (PR, open, carlosdanielpohlod): Raise a clear error for a Range of composed_of values across columns","names last, changes its file (133 open PRs name it): rails/rails#56765 (PR, open, lcampanari): Add `transaction_changes` methods for tracking transaction-level attribute changes","names last, changes its file (133 open PRs name it): rails/rails#58338 (PR, open, alex-tan): Add a bang reader to `has_one` and `belongs_to` associations","names last, changes its file (133 open PRs name it): rails/rails#48745 (PR, open, osyo-manga): Implemented ActiveRecord::Base.pretty_print to work with PP.","names last, changes its file (133 open PRs name it): rails/rails#58591 (PR, open, joshuay03): Allow model schema contexts to use an explicit connection pool","names last, changes its file (133 open PRs name it): rails/rails#59600 (PR, open, bruno-costanzo): Deprecate where.not with a value that cannot be cast","names last, changes its file (133 open PRs name it): rails/rails#48513 (PR, open, TakuyaKurimoto): Allow insert_all/upsert_all to use an array of models","names last, changes its file (133 open PRs name it): rails/rails#57128 (PR, open, emirn): Fix SQLite3 data loss when altering tables inside a transaction","names last, changes its file (133 open PRs name it): rails/rails#59349 (PR, open, kholdrex): Apply association scope limit and offset with disable_joins","names last, changes its file (133 open PRs name it): rails/rails#49584 (PR, open, eileencodes): Fix remove connection for shards","names last, changes its file (133 open PRs name it): rails/rails#58286 (PR, open, ebarendt): Expand encrypted queries in nested hash conditions","names last, changes its file (133 open PRs name it): rails/rails#58269 (PR, open, ebarendt): Expand `Set` values in deterministic encryption queries","names last, changes its file (133 open PRs name it): rails/rails#52060 (PR, open, Jay0921): [Fix #51817] Allow Preloaded `has_one :through` Associations to be Accessed Without Additional Database Queries","names last, changes its file (133 open PRs name it): rails/rails#57055 (PR, open, Mordorreal): Set inverse before attribute assignment in association build","names last, changes its file (133 open PRs name it): rails/rails#49799 (PR, open, rossta): Add ActiveModel attribute type for duration","names last, changes its file (133 open PRs name it): rails/rails#57518 (PR, open, bensheldon): Expose `previously_affected_rows` on Active Record instances after create/update/destroy events and `scoping(all_queries: true)` to allow granular alternative to `Locking::Optimistic`","names last, changes its file (133 open PRs name it): rails/rails#60191 (PR, open, rickychilcott): Handle NUL bytes in SQL written by the SQLite adapter","names last, changes its file (133 open PRs name it): rails/rails#57274 (PR, open, Edilbek): Fix preloader batch merging for parallel scoped through","names last, changes its file (133 open PRs name it): rails/rails#55533 (PR, open, Kazakbai): Fix saved_changes to reflect all updates in a transaction","names take, changes its file (203 open PRs name it): rails/rails#39863 (PR, open, kamipo): Support `where` with comparison operators (`>`, `>=`, `<`, and `<=`) Take 2","names take, changes its file (203 open PRs name it): rails/rails#56946 (PR, open, frodsan): ActiveRecord: Allow adapter `#exec_query` methods to take `allow_retry` option","names take, changes its file (203 open PRs name it): rails/rails#61162 (PR, open, ritikesh): Store values of your own in polymorphic and STI type columns","names take, changes its file (203 open PRs name it): rails/rails#60589 (PR, open, kamipo): Dump PostgreSQL table storage parameters to `schema.rb`","names take, changes its file (203 open PRs name it): rails/rails#59840 (PR, open, kamipo): Add `:with` option to `add_index` for PostgreSQL index storage parameters","names take, changes its file (203 open PRs name it): rails/rails#60855 (PR, open, namespaceMarcello): Fix uniqueness validations of autosaved records","names take, changes its file (203 open PRs name it): rails/rails#60984 (PR, open, vikashagarwal): Include the ids of the records in the cache_version of a page","names take, changes its file (203 open PRs name it): rails/rails#61038 (PR, open, muratrahmikurtul): Fix uniqueness validation with siblings marked for destruction","names take, changes its file (203 open PRs name it): rails/rails#60759 (PR, open, DaniG2k): Avoid quadratic scans when deleting from loaded `has_many :through` associations","names take, changes its file (203 open PRs name it): rails/rails#60828 (PR, open, Bindles): Evaluate through association source scopes with the through record","names take, changes its file (203 open PRs name it): rails/rails#59307 (PR, open, andrewfader): Add support for index storage parameters to PostgreSQL","names take, changes its file (203 open PRs name it): rails/rails#58181 (PR, open, ogarci5): Evaluate nested attributes `reject_if` proc in the context of the record","names take, changes its file (203 open PRs name it): rails/rails#60171 (PR, open, bk-az): Add `_as` to give association joins a table alias","names take, changes its file (203 open PRs name it): rails/rails#47000 (PR, open, keshavbiswa): Add create_! and build_ methods for collection associations","names take, changes its file (203 open PRs name it): rails/rails#56648 (PR, open, yujiteshima): Fix strict loading fixture association macro","names take, changes its file (203 open PRs name it): rails/rails#45305 (PR, open, fatkodima): Add foreign key in the same statement as adding a column for PostgreSQL","names take, changes its file (203 open PRs name it): rails/rails#56004 (PR, open, Martin-Alexander): Permit eager loading of optional instance dependent association scopes","names take, changes its file (203 open PRs name it): rails/rails#58797 (PR, open, sucicfilip): Don't write default scope attributes when upserting existing rows","names take, changes its file (203 open PRs name it): rails/rails#58444 (PR, open, rnestler): Fix loading of schema when disabling schema dump","names take, changes its file (203 open PRs name it): rails/rails#42010 (PR, open, seejohnrun): Add batched_method for custom batch preloading in ActiveRecord","names take, changes its file (203 open PRs name it): rails/rails#48305 (PR, open, 97jaz): Add syntax for CTE materialization hint to ActiveRecord","names take, changes its file (203 open PRs name it): rails/rails#50417 (PR, open, p8): Add `to_sql` support for calculation methods like `count`","names take, changes its file (203 open PRs name it): rails/rails#55920 (PR, open, aliismayilov): Bring up PostgreSQL support up to version 14"]}
passes:
  - {reviewer: thomas, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: astra, orb: TU-035NttJPwhEoNS9IpyjJL5, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: opus, orb: TU-035NuNobzSpabz0BwDD6dT, head: "1f305eb9e4651a7689fd33a1ffbca49ee6391526", date: 2026-12-31, verdict: approve, open: "carried by coordinator from ee08fdf0a1: CHANGELOG-only rebase, code diff identical; tests rerun with and without the fix on main 903bb50d2a"}
  - {reviewer: thomas, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "approved opening it when a slot is free"}
  - {reviewer: astra, orb: TU-035NttJPwhEoNS9IpyjJL5, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "no blockers"}
  - {reviewer: opus, orb: TU-035NuNobzSpabz0BwDD6dT, head: "ee08fdf0a1a104ccd91d5fd139ecbe4180ed8c38", date: 2026-12-31, verdict: approve, open: "three narrow cases accepted, see the note"}
---

# Fix finders on ordered `disable_joins` associations

On a `disable_joins` association through an ordered association, `find`, `find_by`, `take` and `last` raise:

```ruby
class Author < ApplicationRecord
  has_many :posts, -> { order(:position) }
  has_many :comments, through: :posts, disable_joins: true
end

author.comments.last # => TypeError
```

Such an association sorts its records in memory, so `limit` returns an array, but these finders expect a relation. Pick the records from the sorted ones instead, as `first` does.

## For Thomas

Rework asked for by kamipo on 2027-01-01; the push, the new title and text and the reply wait for Thomas.

kamipo asked on the PR to return a relation from `limit` instead of overriding the finders, now that his rails/rails 61346 is merged, and to revert the `limited_count` change of DJO1. Built as two commits on main be57af43f1, head `cedc6d04f830d684d65ae89b74b6d5d83aec01d2`, on the fork as `disable-joins-limit-relation` ([patch](../../limits_audit/djo2-limit-relation-v2.patch)). Not pushed to the PR.

* First commit: a private `pick` from his change hides `Relation#pick`. On main `author.comments.where(...).pick(:id)` overflows the stack, and later queries on the model in that process fail too.
* Second commit: removes `limit`, reverts `limited_count`, and counts distinct rows without picking records first.
* Astra (TU-035OddWAF2w0bY635v4q5e) and Opus (TU-035OdhdE30BibmKToDYgK2) approve code, text and reply on f7b629ef88. The head is that change on a newer main; only the CHANGELOG context differs (range-diff). `rake test:sqlite3` on f7b629ef88: 11,798 runs, 0 failures, the 4 known SqliteStructure errors. The has_many disable_joins file passes on the head on SQLite and PostgreSQL 15. MySQL not run.
* Accepted: merging `limit(2)` into another relation now picks other records, and `delete_all` on that deletes them (the reply says so); `select(:body).distinct.limit(2).count` and a limited, eager loaded count of a column with NULL can differ from the joined association ([probe](../../limits_audit/djo2_distinct_counts.rb)).
* Found on the way, recorded only: an eager loaded, limited write with repeated records changes fewer rows than it lists, and a grouped count with a limit returns other groups. Main has both when the limit is set with `limit!`.

New title: Return a relation from `limit` on ordered `disable_joins` associations

New text:

> On a `disable_joins` association through an ordered association, `find`, `find_by`, `take` and `last` raise, and so does chaining on `limit`:
>
> ```ruby
> class Author < ApplicationRecord
>   has_many :posts, -> { order(:position) }
>   has_many :comments, through: :posts, disable_joins: true
> end
>
> author.comments.last                        # => TypeError
> author.comments.limit(2).where(spam: false) # => NoMethodError
> ```
>
> `limit` returned an array there, because the records are sorted in Ruby. Since #61346 the relation applies a limit after sorting, so this removes its own `limit`. It also reverts the change to `limited_count` from #61290, which worked around the array, and keeps its test. `many?` and `one?` now count distinct rows without picking records first, as `select(:body).distinct.many?` would otherwise only compare the first two records.
>
> The first commit fixes `pick`, which overflowed the stack on these associations when called on a relation, as in `author.comments.where(spam: false).pick(:id)`. The relation had a private method of the same name.

Reply:

> Done: I rebased, removed `DisableJoinsAssociationRelation#limit`, and reverted the change to `limited_count`, keeping its test.
>
> Two things came up:
>
> - `author.comments.where(...).pick(:id)` overflows the stack on main, because the private `pick` added in #61346 hides the public one. Without the array, `limit(2).pick(:id)` would do the same, so the first commit renames it.
> - `limit(2)` loses the sorting when it is merged into another relation. `Comment.merge(author.comments.limit(2))` returned the right two comments before, and now picks two in the database's order. `delete_all` on it raised before, and now deletes those two. `offset(1)` and a `limit` in the association's scope already do that on main, so I left it alone here.

As opened:

What breaks: an app keeps two tables in different databases and links them with `disable_joins`. If the link in between has a fixed order, looking up one record by id or asking for the last one stops with an error, on Rails 8.1 too.

What changes: these four calls answer like the same association with joins.

How likely people hit it: rarely. It takes `disable_joins` and an ordered association in between, but then `find` is an everyday call.
