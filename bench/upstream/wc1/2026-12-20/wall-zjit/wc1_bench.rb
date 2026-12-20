# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  create_table :wc1_authors, force: true do |t|
    t.string :name
  end
  create_table :wc1_posts, force: true do |t|
    t.integer :wc1_author_id
    t.string :title
    t.boolean :published, default: true
  end
  create_table :wc1_comments, force: true do |t|
    t.integer :wc1_post_id
    t.string :body
  end
end

class Wc1Author < ActiveRecord::Base
  self.table_name = "wc1_authors"
  has_many :wc1_posts, foreign_key: :wc1_author_id
end

class Wc1Post < ActiveRecord::Base
  self.table_name = "wc1_posts"
  belongs_to :wc1_author, foreign_key: :wc1_author_id
  has_many :wc1_comments, foreign_key: :wc1_post_id
end

class Wc1Comment < ActiveRecord::Base
  self.table_name = "wc1_comments"
  belongs_to :wc1_post, foreign_key: :wc1_post_id
end

author = Wc1Author.create!(name: "Alice")
post = Wc1Post.create!(wc1_author: author, title: "Hello", published: true)
Wc1Comment.create!(wc1_post: post, body: "First")

UpstreamBench.report("joins(:wc1_author).to_sql") { Wc1Post.joins(:wc1_author).to_sql }
UpstreamBench.report("joins(:wc1_author, :wc1_comments).to_sql") { Wc1Post.joins(:wc1_author, :wc1_comments).to_sql }
UpstreamBench.report("left_joins(:wc1_author, :wc1_comments).to_sql") { Wc1Post.left_joins(:wc1_author, :wc1_comments).to_sql }
UpstreamBench.report("eager_load(:wc1_author, :wc1_comments).to_a") { Wc1Post.eager_load(:wc1_author, :wc1_comments).to_a }
