# limits_per_record :through associations next to the association they go through, and under a condition on its table.
# The newest comment is 2 (has_one), the two newest are 3 and 4 (has_many); anything else is wrong.
#   ruby has_one_through_link_sibling.rb sqlite|pg|mysql
require "active_record"

case ARGV[0]
when "pg" then ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "lowrail_assoc_repro")
when "mysql" then ActiveRecord::Base.establish_connection(adapter: "mysql2", database: "lowrail_assoc_repro", username: "user", socket: "/run/mysqld/mysqld.sock")
else ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true)
  create_table(:posts, force: true) { |t| t.integer :author_id }
  create_table(:comments, force: true) { |t| t.integer :post_id }
end

class Comment < ActiveRecord::Base; end
class Post < ActiveRecord::Base
  has_many :comments
end
class Author < ActiveRecord::Base
  has_many :posts
  has_one :first_post, -> { order(:id) }, class_name: "Post", limits_per_record: true
  has_one :newest_comment, -> { order(id: :desc) }, through: :first_post, source: :comments, limits_per_record: true
  has_many :top_comments, -> { order(id: :desc).limit(2) }, through: :posts, source: :comments, limits_per_record: true
end

author = Author.create!
2.times { post = Post.create!(author_id: author.id); 2.times { Comment.create!(post_id: post.id) } }

{ newest_comment: :first_post, top_comments: :posts }.each do |name, link|
  { "alone" => Author.eager_load(name), "link first" => Author.eager_load(link, name), "link second" => Author.eager_load(name, link),
    "condition on posts" => Author.eager_load(name).where.not(posts: { id: nil }) }.each do |label, relation|
    result = begin
      Array(relation.to_a.first.public_send(name)).map(&:id).sort.inspect
    rescue ActiveRecord::StatementInvalid => error
      "raises #{error.class}"
    end
    puts "#{name}, #{label}: #{result}"
  end
end
