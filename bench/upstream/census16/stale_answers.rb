# ELM1: the reviewer's cases: things the answer depends on that change without a value write.
require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.instance_eval { create_table(:authors) { _1.string :name }; create_table(:posts) { |t| t.integer :author_id }; create_table(:comments) { |t| t.integer :post_id; t.integer :author_id } }
class Author < ActiveRecord::Base; end
class Comment < ActiveRecord::Base; belongs_to :author; end
class Post < ActiveRecord::Base
  belongs_to :author
  has_many :comments, -> { Thread.current[:filter] ? joins(:author).where(authors: { name: "a" }) : all }
end
a = Author.create!(name: "a"); q = Post.create!(author_id: a.id); Comment.create!(post_id: q.id, author_id: a.id)
try = ->(&b) { b.call rescue "#{$!.class}: #{$!.message[0, 60]}" }
Thread.current[:filter] = true
r = Post.includes(:author).joins(:comments).where(authors: { name: "a" })
puts "scope that changes: exists? #{try.() { r.exists? }}"
Thread.current[:filter] = false
puts "scope that changes: ids #{try.() { r.map(&:id) }.inspect}"
join = +"INNER JOIN authors ON authors.id = posts.author_id"
r = Post.includes(:author).joins(join).where(authors: { name: "a" }); r.eager_loading?
join.replace("INNER JOIN comments ON comments.post_id = posts.id")
puts "caller's string: ids #{try.() { r.map(&:id) }.inspect}"
