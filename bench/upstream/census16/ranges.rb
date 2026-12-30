# frozen_string_literal: true

# script/upstream-bench cases for the Active Record paths this range changed: old pin as base, main as candidate.
require "active_record"
require "sqlite3"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.instance_eval do
  create_table(:authors) { |t| t.string :name; t.integer :posts_count, default: 0; t.timestamps }
  create_table(:posts) { |t| t.string :title; t.integer :author_id; t.timestamps }
  create_table(:comments) { |t| t.string :body; t.integer :post_id; t.timestamps }
  create_table(:tickets) { |t| t.string :title; t.integer :lock_version, default: 0; t.timestamps }
end
class Author < ActiveRecord::Base
  has_many :posts
  has_many :comments, through: :posts
end
class Post < ActiveRecord::Base
  belongs_to :author
  has_many :comments
end
class Reply < ActiveRecord::Base
  self.table_name = "comments"
  belongs_to :post, touch: true
end
class Comment < ActiveRecord::Base
  belongs_to :post
end
class Ticket < ActiveRecord::Base
end
authors = Array.new(10) { |i| Author.create!(name: "Author #{i}") }
authors.each { |a| 2.times { |i| 2.times { |j| Comment.create!(body: "c#{j}", post: a.posts.create!(title: "p#{i}")) } } }
author = authors.first
post = author.posts.first
reply = Reply.find(post.comments.first.id)
ticket = Ticket.create!(title: "a")
n = 0

{
  "lease_connection" => -> { Author.lease_connection },
  "with_connection" => -> { Author.with_connection { _1 } },
  "find" => -> { Author.find(1) },
  "belongs_to load" => -> { post.association(:author).reset; post.author },
  "has_many load" => -> { author.association(:posts).reset; author.posts.load },
  "has_many scope to_sql" => -> { author.association(:posts).reset; author.association(:posts).reset_scope; author.posts.where(title: "x").to_sql },
  "has_many through load" => -> { author.association(:comments).reset; author.comments.load },
  "joins through" => -> { Author.joins(:comments).to_sql },
  "preload has_many" => -> { Author.preload(:posts).load },
  "preload through" => -> { Author.preload(:comments).load },
  "eager_load" => -> { Author.eager_load(:posts).load },
  "update" => -> { post.update!(title: "t#{n += 1}") },
  "update no change" => -> { post.save! },
  "update with touch" => -> { reply.update!(body: "b#{n += 1}") },
  "update with lock_version" => -> { ticket.update!(title: "t#{n += 1}") },
  "create and destroy" => -> { Post.create!(title: "x", author_id: 1).destroy! },
  "touch" => -> { post.touch },
}.each { |name, call| UpstreamBench.report(name, &call) }
