# frozen_string_literal: true

# script/upstream-bench cases for eager-loading.patch. The first three ask more than once; the rest are controls.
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
end
class Post < ActiveRecord::Base
  belongs_to :author
  has_many :comments
end
class Comment < ActiveRecord::Base
  belongs_to :post
end
5.times { |i| Comment.create!(body: "c", post: Post.create!(title: "t#{i}", author: Author.create!(name: "a#{i}"))) }
string_join = "INNER JOIN authors a2 ON a2.id = posts.author_id"

{
  "includes, joins, order on the joined table" => -> { Post.includes(:author).joins(:comments).order("comments.id").load },
  "includes, string join, order on it" => -> { Post.includes(:author).joins(string_join).order("a2.name").load },
  "includes, joins, where on the joined table" => -> { Post.includes(:author).joins(:comments).where(comments: { body: "c" }).load },
  "includes" => -> { Post.includes(:author).load },
  "includes that eager loads" => -> { Post.includes(:author).where(authors: { name: "a1" }).load },
  "where first" => -> { Post.where(title: "t1").first },
  "ten value writes" => -> { Post.where(title: "a").where(author_id: 1).order(:id).limit(1).offset(1).select(:id).distinct.group(:id).readonly.references(:posts) },
}.each { |name, call| UpstreamBench.report(name, &call) }
