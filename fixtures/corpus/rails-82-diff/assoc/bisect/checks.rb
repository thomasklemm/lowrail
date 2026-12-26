# checks.rb CHECK: prints OLD (8-1-stable's behaviour) or NEW (main's) for one association difference, on SQLite.
# Used by git bisect run through bis.sh; anything else (a load error) makes the step skip.
require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors)
  create_table(:profiles) { |t| t.integer :author_id }
  create_table(:posts) { |t| t.integer :author_id; t.string :title }
  create_table(:comments) { |t| t.integer :post_id }
  create_table(:tags)
  create_table(:taggings) { |t| t.integer :tag_id; t.integer :post_id; t.integer :position; t.string :taggable_type; t.integer :taggable_id }
  create_table(:shops, primary_key: [:tenant_id, :id]) { |t| t.integer :tenant_id; t.integer :id }
  create_table(:orders, primary_key: [:tenant_id, :id]) { |t| t.integer :tenant_id; t.integer :id; t.integer :shop_id }
end

class Profile < ActiveRecord::Base; belongs_to :author; end
class Comment < ActiveRecord::Base; belongs_to :post; end
class Tagging < ActiveRecord::Base; default_scope { order(:position, :id) }; belongs_to :tag; belongs_to :post; belongs_to :taggable, polymorphic: true; end
class Post < ActiveRecord::Base
  has_many :comments
  has_many :taggings
  has_many :tags, through: :taggings
  has_many :ordered_tags, -> { order("taggings.position") }, through: :taggings, source: :tag
end
class Tag < ActiveRecord::Base
  has_many :taggings
  has_many :posts, through: :taggings
  has_many :typed_posts, through: :taggings, source: :taggable, source_type: "Post"
end
class Author < ActiveRecord::Base
  has_one :profile
  has_many :posts
  has_many :comments, through: :posts
  has_many :post_titles, -> { select(:id, :title) }, class_name: "Post"
end
class Shop < ActiveRecord::Base
  self.primary_key = [:tenant_id, :id]
  has_many :orders, foreign_key: [:tenant_id, :shop_id]
end
class Order < ActiveRecord::Base
  self.primary_key = [:tenant_id, :id]
end

6.times do |i|
  a = Author.create!(id: i + 1)
  2.times { Profile.create!(author_id: a.id) } if i < 2
  3.times { |j| p = Post.create!(author_id: a.id, title: "p#{i}#{j}"); Comment.create!(post_id: p.id) }
end
3.times { |i| Tag.create!(id: i + 1) }
Post.find_each { |p| [1, 2, 3].each { |t| Tagging.create!(tag_id: t, post_id: p.id, position: (p.id * t) % 4, taggable: p) } }
Shop.insert_all!((1..2).flat_map { |t| (1..4).map { |s| { tenant_id: t, id: s } } })
Order.insert_all!((1..2).flat_map { |t| (1..4).map { |s| { tenant_id: t, id: s, shop_id: s } } })

queries = 0
ActiveSupport::Notifications.subscribe("sql.active_record") { |*, p| queries += 1 unless p[:name] == "SCHEMA" }
count = ->(&b) { queries = 0; b.call; queries }

new = case ARGV[0]
when "sibling_through_order"
  begin
    Post.preload(:tags, :ordered_tags).to_a
    false
  rescue ActiveRecord::StatementInvalid
    true
  end
when "composite_page"
  Shop.order(:tenant_id, :id).limit(2).offset(3).eager_load(:orders).to_a.size == 2
when "find_each_has_one"
  ids = []
  Author.eager_load(:profile).find_each(batch_size: 2) { |a| ids << a.id }
  ids.size == 6
when "post_titles"
  Author.preload(:post_titles).to_a.sum { |a| a.post_titles.size } > 0
when "strict_nested_queries"
  count.() { Author.strict_loading.preload(:comments, comments: :post).map { |a| a.comments.map(&:post) } } == 3
else
  abort "unknown check"
end
puts new ? "NEW" : "OLD"
