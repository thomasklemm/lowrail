# frozen_string_literal: true

# script/upstream-bench cases for the association-scope, join and string-scan merges: first parent as base, merge as candidate.
require "active_record"
require "sqlite3"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.instance_eval do
  create_table(:authors) { |t| t.string :name }
  create_table(:posts) { |t| t.string :title; t.integer :author_id }
  create_table(:comments) { |t| t.string :body; t.integer :post_id }
end
class Author < ActiveRecord::Base
  has_many :posts
  has_many :comments, through: :posts
end
class Post < ActiveRecord::Base
  belongs_to :author
  has_many :comments
end
class Comment < ActiveRecord::Base
  belongs_to :post
end
author = Author.create!(name: "a")
author.posts.create!(title: "t").comments.create!(body: "c")
string_join = "LEFT OUTER JOIN authors AS account_authors ON account_authors.id = posts.author_id AND account_authors.name = 'a'"

{
  "joins" => -> { Author.joins(:posts).to_sql },
  "joins through" => -> { Author.joins(:comments).to_sql },
  "has_many where to_sql" => -> { author.posts.where(title: "x").to_sql },
  "has_many through where to_sql" => -> { author.comments.where(body: "x").to_sql },
  "includes, string join, references" => -> { Post.includes(:author).joins(string_join).references(:account_authors).load },
}.each { |name, call| UpstreamBench.report(name, &call) }
