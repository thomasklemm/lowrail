# Issue for rails/rails, posted 2027-01-01 as 61375 with Thomas's OK

Title: `eager_load` of a limited `:through` association beside its link is wrong on SQLite and MariaDB

### Steps to reproduce

```ruby
# frozen_string_literal: true

require "bundler/inline"

gemfile(true) do
  source "https://rubygems.org"

  gem "rails", github: "rails/rails", branch: "main"

  gem "sqlite3"
end

require "active_record"
require "minitest/autorun"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")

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
  has_many :posts
  has_many :top_comments, -> { order(id: :desc).limit(2) },
    through: :posts, source: :comments, limits_per_record: true
end

class BugTest < ActiveSupport::TestCase
  setup do
    author = Author.create!
    2.times do
      post = Post.create!(author_id: author.id)
      3.times { post.comments.create! }
    end
    @newest = author.top_comments.to_a
    assert_equal 2, @newest.size
  end

  teardown { [Comment, Post, Author].each(&:delete_all) }

  test "eager_load of the association alone" do
    assert_equal @newest, Author.eager_load(:top_comments).sole.top_comments.sort_by { -_1.id }
  end

  test "eager_load after its link" do
    assert_equal @newest, Author.eager_load(:posts, :top_comments).sole.top_comments.sort_by { -_1.id }
  end

  test "eager_load before its link" do
    assert_equal @newest, Author.eager_load(:top_comments, :posts).sole.top_comments.sort_by { -_1.id }
  end
end
```

### Expected behavior

Each `eager_load` loads the author's two newest comments, as `author.top_comments` and `eager_load(:top_comments)` alone do.

### Actual behavior

`eager_load(:posts, :top_comments)` picks two comments for each post instead of two for the author, so it loads four. `eager_load(:top_comments, :posts)` raises `ActiveRecord::StatementInvalid`: `no such column: posts.id`.

The same happens on MariaDB. PostgreSQL and MySQL 8, which use `LATERAL`, are right.

### System configuration

**Rails version**: main (789de24219)

**Ruby version**: 4.1.0
