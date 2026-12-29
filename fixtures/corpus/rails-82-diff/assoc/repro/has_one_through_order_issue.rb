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
