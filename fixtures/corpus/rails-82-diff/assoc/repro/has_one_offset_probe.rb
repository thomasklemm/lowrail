# Exactness probe for the has_one offset fix: for has_one shapes around the changed condition, eager_load with and
# without owner pagination against loading each owner's association on its own, under limits_per_record.
#   ruby has_one_offset_probe.rb sqlite|pg|mysql   prints one line per shape and strategy
require "active_record"

case ARGV[0]
when "pg" then ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "lowrail_assoc_repro")
when "mysql" then ActiveRecord::Base.establish_connection(adapter: "mysql2", database: "lowrail_assoc_repro", username: "user", socket: "/run/mysqld/mysqld.sock")
else ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true)
  create_table(:posts, force: true) { |t| t.integer :author_id; t.integer :score }
  create_table(:comments, force: true) { |t| t.integer :post_id }
  create_table(:addresses, force: true) { |t| t.integer :author_id }
end

class Comment < ActiveRecord::Base; end
class Address < ActiveRecord::Base; end
class Post < ActiveRecord::Base
  has_many :comments
end
class Author < ActiveRecord::Base
  self.limits_per_record_by_default = true
  belongs_to :address, -> { order(:id).offset(1) }, optional: true, foreign_key: :id, primary_key: :author_id
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post"
  has_one :negative_offset, -> { order(:id).offset(-1) }, class_name: "Post"
  has_one :latest_post, -> { order(id: :desc) }, class_name: "Post"
  has_one :limit1_offset, -> { order(:id).limit(1).offset(1) }, class_name: "Post"
  has_one :limit2_offset, -> { order(:id).limit(2).offset(1) }, class_name: "Post"
  has_one :scored_second, -> { where("score > 0").order(score: :desc, id: :asc).offset(1) }, class_name: "Post"
  has_one :first_post, -> { order(:id) }, class_name: "Post"
  has_one :first_post_second_comment, -> { order(:id).offset(1) }, through: :first_post, source: :comments
  has_many :posts_after_first, -> { order(:id).offset(1) }, class_name: "Post"
end

r = Random.new(1)
6.times do |i|
  a = Author.create!(id: i + 1)
  Address.create!(author_id: a.id) if i.even?
  (i % 4).times { |j| p = Post.create!(id: 10 * (i + 1) + j, author_id: a.id, score: r.rand(0..3)); r.rand(0..3).times { Comment.create!(post_id: p.id) } }
end

show = ->(v) { v.respond_to?(:map) ? v.map(&:id) : v&.id }
%i[second_post negative_offset latest_post limit1_offset limit2_offset scored_second first_post_second_comment posts_after_first address].each do |name|
  [[nil, nil], [3, 1], [2, 0]].each do |limit, offset|
    base = Author.order(:id)
    base = base.limit(limit).offset(offset) if limit
    lazy = begin
      base.map { |a| [a.id, show.(Author.find(a.id).public_send(name))] }
    rescue => e
      "#{e.class}"
    end
    eager = begin
      base.eager_load(name).map { |a| [a.id, show.(a.public_send(name))] }
    rescue => e
      "#{e.class}"
    end
    puts "#{name} limit=#{limit.inspect} offset=#{offset.inspect} #{lazy == eager ? 'OK' : 'DIFF'} lazy=#{lazy.inspect} eager=#{eager.inspect}"
  end
end
