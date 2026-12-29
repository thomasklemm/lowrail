---
id: HOL2
repo: rails/rails
kind: fix
area: "Active Record, limits_per_record ordered has_one :through in eager_load"
reviewer: astra
branch: thomasklemm/has-one-through-order-limits-per-record
head: "b495e4bec67d490ca669db780a20c88a1472c0a4"
base: main
built_on: "e74ea732ce703f13c54667a8408c4674448e9d12"
introduced_by: 61031
depends_on: [HOL1]
stacked_on: HOL1
alternative_of:
thread: T-01a2b42e-995f-77d8-bd5b-fd3688ae0710
evidence: [docs/upstream/rails-82-associations.md, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_offset_probe.rb, fixtures/corpus/rails-82-diff/assoc/repro/has_one_through_order_issue.rb, fixtures/corpus/rails-82-diff/patches/hol2-has-one-through-order-limits-per-record.patch, fixtures/corpus/rails-82-diff/patches/hol2-alternative-correlated-key.patch, fixtures/corpus/rails-82-diff/patches/hol2-simplified-match-one-record.patch, bench/upstream/rails_82_assoc/runs-2026-12-29-hol2.tar.xz, bench/upstream/rails_82_assoc/runs-2026-12-29-hol2-simplified.tar.xz]
impact: "Unreleased, opt-in. Eager loading, joins and left joins of a `has_one :through` whose scope only orders, with `limits_per_record` on: the join is never split per owner, so an owner keeps an arbitrary record of the chain and paginated owners come back wrong. No released Rails version includes the option."
rank: 31
risky: false
state: held
note: "2026-12-29 15:05 UTC: a contributor asked on the issue whether it is free; answered yes and named the match_one_record attempt (comment 8189815634). We do not work on a fix. 2026-12-29: reported as rails issue 61155 (Thomas: open a PR if the simplified fix is clean, otherwise the issue; the simplified fix broke raw SQL orders and fallback_order). Script rerun from GitHub on main e74ea732ce: still fails. 2026-12-29: found by the 8.2 association differential under HOL1. Still wrong on main e74ea732ce; no open PR covers it (chaadow's 61138 changes source_type links only). Head b495e4bec6 (stacked on HOL1 61153) splits the ordered has_one :through per owner via own_limits?/partition_join. It fixes the probe shapes but Astra found, and I reproduced on SQLite, PostgreSQL and MariaDB, that it hides the link table (posts) inside the subquery: eager_load(:newest_comment, :first_post) and eager_load(:newest_comment).where.not(posts: {id: nil}) raise StatementInvalid where main runs, an outer where on posts fails, and fallback_order(id: :desc) now partitions. Do not open b495e4bec6. Astra's alternative on 987d2e2434 (correlated LIMIT 1 key match for an ordered has_one through one link to a collection; independent of HOL1) passes scope tests 93/163/96, its test fails without it, and in the probes it fixes ordered, ranked, distinct, select, explicit-join, SQL-order and link-offset shapes with sibling eager loads working and nothing newly wrong; nested through and PostgreSQL distinct stay wrong. It is a new code path behind a seven-part guard written by the reviewer, so it waits for Thomas or the coordinator to choose before adopting and re-reviewing. Coordinator decision (2026-12-29): don't adopt the alternative (seven-part guard, nested through still wrong, kamipo changing this code daily); keep both patches in the record. The body below is now an issue draft for rails/rails, not a PR body: its script, in the style of Rails' bug report template, fails on main e74ea732ce on SQLite (eager_load gives comment 1 where lazy loading and preload give 2; pluck(:id) gives [1, 1]). No open issue or PR covers it (searched limits_per_record: only 61153 and 61138). Not posted: a new issue needs Thomas's OK. 2026-12-29, one more attempt at a PR (Thomas prefers one): reusing match_one_record at index 0 for a has_one :through cuts Astra's guard to three lines and fixes ordered, ranked, distinct, select, explicit-join and link-offset shapes with sibling eager loads and outer posts conditions working, but its aliased subquery mis-reads SQL-string orders (order('comments.id DESC') and order('posts.rank DESC, comments.id DESC') load comment 5 instead of 7 on PostgreSQL, where main loads 7) and fallback_order(id: :desc) loads the wrong comment on SQLite; nested through stays wrong. Widening picks_one_record? to has_one? everywhere also makes nested-through links stop where lazy loading does not. Stopped as instructed, no second design; the coordinator opens the issue. Held."
ownership: {date: 2026-12-29, checked: ["open PRs cross-referencing #61031","open PRs naming join_constraints, partition_join, own_limits? that change activerecord/lib/active_record/associations/join_dependency/join_association.rb"], hits: ["names join_constraints, changes its file (2 open PRs name it): rails/rails#60425 (PR, open, gmcgibbon): Bind has_many :through join-table scopes to the aliased join table","names join_constraints, changes its file (2 open PRs name it): rails/rails#55358 (PR, open, endenis): [Fix #55177] Put conditions into where clause instead of join constraints"]}
passes:
  - {reviewer: astra, orb: T-01a2b46e-f48b-704b-8ec8-8e3da2d100d3, head: "b495e4bec67d490ca669db780a20c88a1472c0a4", date: 2026-12-29, verdict: changes, open: "partition hides the link table: sibling eager_load of the link and outer posts conditions raise; outer where(posts) breaks; fallback_order partitions; narrower alternative (correlated key match, independent of HOL1) offered as a prototype for delta review; body wording changes"}
---

# `eager_load` of an ordered `has_one :through` with `limits_per_record` keeps the wrong record

### Steps to reproduce

```ruby
# frozen_string_literal: true

require "bundler/inline"

gemfile(true) do
  source "https://rubygems.org"

  gem "rails", github: "rails/rails", branch: "main"

  gem "sqlite3"
end

require "active_record/railtie"
require "minitest/autorun"

# This connection will do for database-independent bug reports.
ENV["DATABASE_URL"] = "sqlite3::memory:"

class TestApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false
  config.logger = Logger.new($stdout)
  config.secret_key_base = "secret_key_base"

  config.active_record.encryption.primary_key = "primary_key"
  config.active_record.encryption.deterministic_key = "deterministic_key"
  config.active_record.encryption.key_derivation_salt = "key_derivation_salt"
end
Rails.application.initialize!

ActiveRecord::Schema.define do
  create_table :authors, force: true do |t|
  end

  create_table :posts, force: true do |t|
    t.integer :author_id
  end

  create_table :comments, force: true do |t|
    t.integer :post_id
  end
end

class Comment < ActiveRecord::Base
end

class Post < ActiveRecord::Base
  has_many :comments
end

class Author < ActiveRecord::Base
  has_one :first_post, -> { order(:id) }, class_name: "Post", limits_per_record: true
  has_one :newest_comment, -> { order(id: :desc) }, through: :first_post,
    source: :comments, limits_per_record: true
end

class BugTest < ActiveSupport::TestCase
  def test_eager_load_keeps_the_record_the_order_picks
    author = Author.create!
    post = Post.create!(author_id: author.id)
    post.comments.create!
    newest = post.comments.create!

    assert_equal newest, Author.find(author.id).newest_comment
    assert_equal newest, Author.preload(:newest_comment).find(author.id).newest_comment
    assert_equal newest, Author.eager_load(:newest_comment).find(author.id).newest_comment
    assert_equal [author.id], Author.eager_load(:newest_comment).pluck(:id)
  end
end
```

### Expected behavior

`eager_load` loads the author's newest comment (id 2), as loading the association on its own and `preload` do, and returns one row per author.

### Actual behavior

`eager_load` loads comment 1, and `Author.eager_load(:newest_comment).pluck(:id)` returns the author once per comment (`[1, 1]`). The order of `newest_comment` never reaches the join, which takes every comment of the post:

```sql
SELECT "authors"."id" AS t0_r0, "comments"."id" AS t1_r0, "comments"."post_id" AS t1_r1 FROM "authors"
LEFT OUTER JOIN "posts" ON "posts"."author_id" = "authors"."id" AND "posts"."id" = (SELECT "posts_one"."id" FROM "posts" AS "posts_one" WHERE "posts_one"."author_id" = "posts"."author_id" ORDER BY "posts_one"."id" ASC LIMIT ?)
LEFT OUTER JOIN "comments" ON "comments"."post_id" = "posts"."id"
WHERE "authors"."id" = ? LIMIT ?
```

I tried splitting the association per owner in `partition_join`, as an `offset` does. That picks the right comment but moves the `posts` join into the subquery, so an outer condition on `posts`, such as `eager_load(:newest_comment).where.not(posts: { id: nil })`, or eager loading `first_post` beside it, raises `StatementInvalid`.

### System configuration

**Rails version**: main (e74ea732ce)

**Ruby version**: 4.1.0
