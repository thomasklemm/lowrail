# Probe for has_one :through with limits_per_record: for each through shape, preload and eager_load (all owners
# and two pages) against loading each owner's association on its own.
#   ruby has_one_through_offset_probe.rb sqlite|pg|mysql   prints one line per shape, page and strategy
require "active_record"

case ARGV[0]
when "pg" then ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "lowrail_assoc_repro")
when "mysql" then ActiveRecord::Base.establish_connection(adapter: "mysql2", database: "lowrail_assoc_repro", username: "user", socket: "/run/mysqld/mysqld.sock")
else ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Base.limits_per_record_by_default = true
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true)
  create_table(:posts, force: true) { |t| t.integer :author_id; t.integer :rank }
  create_table(:comments, force: true) { |t| t.integer :post_id; t.integer :rank }
  create_table(:replies, force: true) { |t| t.integer :comment_id }
  create_table(:cities, force: true)
  create_table(:addresses, force: true) { |t| t.integer :author_id; t.integer :city_id }
  create_table(:videos, force: true)
  create_table(:taggings, force: true) { |t| t.integer :author_id; t.string :item_type; t.integer :item_id }
end

class Reply < ActiveRecord::Base; end
class City < ActiveRecord::Base; end
class Video < ActiveRecord::Base; end
class Address < ActiveRecord::Base
  belongs_to :city, optional: true
  belongs_to :city_after_first, -> { offset(1) }, class_name: "City", foreign_key: :city_id, optional: true
end
class Tagging < ActiveRecord::Base
  belongs_to :item, polymorphic: true, optional: true
end
class Comment < ActiveRecord::Base
  has_many :replies
  has_one :first_reply, -> { order(:id) }, class_name: "Reply"
end
class Post < ActiveRecord::Base
  has_many :comments
  has_many :comments_after_first, -> { order(:id).offset(1) }, class_name: "Comment"
  has_many :replies, through: :comments
  has_one :first_comment, -> { order(:id) }, class_name: "Comment"
  has_one :second_comment, -> { order(:id).offset(1) }, class_name: "Comment"
  has_one :first_comment_first_reply, through: :first_comment, source: :first_reply
end
class Author < ActiveRecord::Base
  # Links
  has_one :first_post, -> { order(:id) }, class_name: "Post"
  has_one :any_post, class_name: "Post"
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post"
  has_one :address, -> { order(:id) }
  has_one :second_address, -> { order(:id).offset(1) }, class_name: "Address"
  has_one :first_tagging, -> { order(:id) }, class_name: "Tagging"
  has_one :first_comment, -> { order(:id) }, through: :first_post, source: :comments

  # Offset on the through association, has_one link, has_many source
  has_one :t_off_ordered, -> { order(:id).offset(1) }, through: :first_post, source: :comments
  has_one :t_off_desc, -> { order(rank: :desc, id: :desc).offset(1) }, through: :first_post, source: :comments
  has_one :t_off_unordered_link, -> { order(:id).offset(1) }, through: :any_post, source: :comments
  has_one :t_negative_off, -> { order(:id).offset(-1) }, through: :first_post, source: :comments
  has_one :t_limit2, -> { order(:id).limit(2) }, through: :first_post, source: :comments
  has_one :t_limit2_off, -> { order(:id).limit(2).offset(1) }, through: :first_post, source: :comments
  has_one :t_limit_off, -> { order(:id).limit(1).offset(1) }, through: :first_post, source: :comments
  # Ordered, no offset (control: picks one by order)
  has_one :t_ordered, -> { order(id: :desc) }, through: :first_post, source: :comments
  has_one :t_ordered_rank, -> { order(:rank, :id) }, through: :first_post, source: :comments
  # Offset on the through link
  has_one :t_link_off, -> { order(:id) }, through: :second_post, source: :comments
  has_one :t_link_off_unordered, through: :second_post, source: :comments
  has_one :t_both_off, -> { order(:id).offset(1) }, through: :second_post, source: :comments
  # Offset on the source
  has_one :t_source_off, through: :first_post, source: :comments_after_first
  # belongs_to source
  has_one :t_bt_city, through: :address, source: :city
  has_one :t_bt_city_ordered, -> { order(id: :desc) }, through: :address, source: :city
  has_one :t_bt_city_off, -> { offset(1) }, through: :address, source: :city
  has_one :t_bt_city_link_off, through: :second_address, source: :city
  has_one :t_bt_source_off, through: :address, source: :city_after_first
  # Nested through
  has_one :t_nested_off, -> { order(:id).offset(1) }, through: :first_comment, source: :replies
  has_one :t_nested_ordered, -> { order(id: :desc) }, through: :first_comment, source: :replies
  has_one :t_source_through_off, -> { order(:id).offset(1) }, through: :first_post, source: :replies
  # Source that is itself a has_one :through, and a has_one source with an offset
  has_one :t_source_hot, through: :first_post, source: :first_comment_first_reply
  has_one :t_source_hot_ordered, -> { order(id: :desc) }, through: :first_post, source: :first_comment_first_reply
  has_one :t_source_hot_off, -> { order(:id).offset(1) }, through: :first_post, source: :first_comment_first_reply
  has_one :t_source_has_one_off, through: :first_post, source: :second_comment
  # source_type
  has_one :t_source_type, through: :first_tagging, source: :item, source_type: "Post"
  has_one :t_source_type_ordered, -> { order(id: :desc) }, through: :first_tagging, source: :item, source_type: "Post"
  has_one :t_link_off_desc, -> { order(id: :desc) }, through: :second_post, source: :comments
  has_one :t_source_type_off, -> { order(:id).offset(1) }, through: :first_tagging, source: :item, source_type: "Post"
end

# Owners with zero, one and many posts, comments, replies and addresses.
r = Random.new(3)
cities = 3.times.map { City.create! }
post_id = 0
8.times do |i|
  a = Author.create!(id: i + 1)
  [0, 1, 3, 2, 0, 4, 1, 3][i].times do
    p = Post.create!(id: post_id += 1, author_id: a.id, rank: r.rand(0..2))
    r.rand(0..3).times { c = Comment.create!(post_id: p.id, rank: r.rand(0..2)); r.rand(0..2).times { Reply.create!(comment_id: c.id) } }
  end
  [0, 1, 2, 0, 1, 2, 2, 1][i].times { Address.create!(author_id: a.id, city_id: (cities.sample(random: r).id if r.rand(4) > 0)) }
  [0, 2, 1, 2, 0, 1, 2, 1][i].times do
    item = r.rand(2).zero? ? (Post.where(author_id: a.id).first || Video.create!) : Video.create!
    Tagging.create!(author_id: a.id, item: item)
  end
end

names = Author.reflect_on_all_associations.map(&:name).grep(/\At_/)
names = names.select { |n| n.to_s.match?(ARGV[1]) } if ARGV[1]
names.each do |name|
  [[nil, nil], [3, 1], [2, 4]].each do |limit, offset|
    base = Author.order(:id)
    base = base.limit(limit).offset(offset) if limit
    attempt = ->(&blk) { begin; blk.call; rescue => e; "#{e.class}: #{e.message[0, 60]}"; end }
    lazy = attempt.() { base.map { |a| [a.id, Author.find(a.id).public_send(name)&.id] } }
    preload = attempt.() { base.preload(name).map { |a| [a.id, a.public_send(name)&.id] } }
    eager = attempt.() { base.eager_load(name).map { |a| [a.id, a.public_send(name)&.id] } }
    flag = [preload, eager].map { |v| v == lazy ? "ok" : "DIFF" }
    puts "#{name} page=#{limit.inspect}/#{offset.inspect} preload=#{flag[0]} eager=#{flag[1]} lazy=#{lazy.inspect}" \
      "#{" preload=#{preload.inspect}" if flag[0] == "DIFF"}#{" eager=#{eager.inspect}" if flag[1] == "DIFF"}"
  end
end
