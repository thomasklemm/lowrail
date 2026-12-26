# Association differential: run with each Rails tree against one adapter, diff the outputs.
#   TREE=81|main ruby harness.rb sqlite|pg|mysql OUT_PREFIX [config]
# config: default (library defaults, the 8.1 upgrade case) or lpr (main only: limits_per_record_by_default).
# Each case prints one line: name \t result, where result holds the records in order, queries run while loading
# and while reading the loaded tree, the exception, and deprecations. SQL goes to OUT_PREFIX.sql, allocations
# (second run of each case) to OUT_PREFIX.alloc.
require "active_record"
require "json"

ADAPTER, OUT, CONFIG = ARGV[0], ARGV[1], (ARGV[2] || "default") unless defined?(ADAPTER)
TREE = ENV.fetch("TREE")

db = "lowrail_assoc_#{TREE}_#{CONFIG}"
case ADAPTER
when "sqlite"
  path = "/tmp/assoc-#{TREE}-#{CONFIG}.sqlite3"
  File.delete(path) if File.exist?(path)
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: path)
when "pg"
  ActiveRecord::Base.establish_connection(adapter: "postgresql", database: db)
when "mysql"
  ActiveRecord::Base.establish_connection(adapter: "mysql2", database: db, username: "user",
    socket: "/run/mysqld/mysqld.sock")
end
ActiveRecord::Base.limits_per_record_by_default = true if CONFIG == "lpr"

$deprecations = []
ActiveRecord.deprecator.behavior = ->(message, *) { $deprecations << message.lines.first.strip[0, 160] }

ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  %i[line_items orders shops categorizations categories taggings tags videos comments posts profiles authors orgs].each do |t|
    drop_table t, if_exists: true
  end
  create_table(:orgs) { |t| t.string :name }
  create_table(:authors) { |t| t.string :name; t.integer :score; t.integer :org_id }
  create_table(:profiles) { |t| t.integer :author_id; t.string :bio }
  create_table(:posts) do |t|
    t.integer :author_id; t.string :title; t.integer :score; t.boolean :published; t.string :type
    t.integer :comments_count, default: 0, null: false
  end
  create_table(:comments) { |t| t.integer :post_id; t.string :body; t.integer :score; t.boolean :hidden }
  create_table(:videos) { |t| t.integer :author_id; t.string :title }
  create_table(:tags) { |t| t.string :name }
  create_table(:taggings) { |t| t.integer :tag_id; t.string :taggable_type; t.integer :taggable_id; t.integer :position }
  create_table(:categories) { |t| t.string :name }
  create_table(:categorizations) { |t| t.integer :author_id; t.integer :category_id; t.boolean :active }
  create_table(:shops, primary_key: [:tenant_id, :id]) { |t| t.integer :tenant_id; t.integer :id; t.string :name }
  create_table(:orders, primary_key: [:tenant_id, :id]) do |t|
    t.integer :tenant_id; t.integer :id; t.integer :shop_id; t.integer :amount
  end
  create_table(:line_items, primary_key: [:tenant_id, :id]) do |t|
    t.integer :tenant_id; t.integer :id; t.integer :order_id; t.integer :qty
  end
end

class Org < ActiveRecord::Base
  has_many :authors
  has_many :posts, through: :authors
  has_many :comments, through: :posts
  has_one :top_author, -> { order(score: :desc, id: :asc) }, class_name: "Author"
end

class Author < ActiveRecord::Base
  belongs_to :org, optional: true
  has_one :profile, inverse_of: :author
  has_one :latest_profile, -> { order(id: :desc) }, class_name: "Profile"
  has_many :posts, inverse_of: :author
  has_many :posts_by_score, -> { order(score: :desc, id: :asc) }, class_name: "Post"
  has_many :published_posts, -> { where(published: true).order(:id) }, class_name: "Post"
  has_many :top3_posts, -> { order(score: :desc, id: :asc).limit(3) }, class_name: "Post"
  has_many :posts_after_first, -> { order(:id).offset(1) }, class_name: "Post"
  has_many :post_titles, -> { select(:id, :title).order(:id) }, class_name: "Post"
  has_one :top_post, -> { order(score: :desc, id: :asc) }, class_name: "Post"
  has_one :latest_post, -> { order(id: :desc) }, class_name: "Post"
  has_one :tie_post, -> { order(score: :desc) }, class_name: "Post"          # ties: order not total
  has_one :any_published, -> { where(published: true) }, class_name: "Post"   # no order
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post"
  has_one :latest_published, -> { where(published: true).order(id: :desc) }, class_name: "Post"
  has_many :special_posts, -> { order(:id) }, class_name: "SpecialPost"
  has_one :latest_special, -> { order(id: :desc) }, class_name: "SpecialPost"
  has_many :comments, through: :posts
  has_many :ordered_comments, -> { order(score: :desc, id: :asc) }, through: :posts, source: :comments
  has_many :limited_comments, -> { order(:id).limit(4) }, through: :posts, source: :comments
  has_many :top_post_comments, -> { order(:id) }, through: :top_post, source: :comments
  has_one :top_post_best_comment, through: :top_post, source: :best_comment
  has_one :latest_post_latest_comment, through: :latest_post, source: :latest_comment
  has_many :post_tags, through: :posts, source: :tags
  has_many :distinct_post_tags, -> { distinct }, through: :posts, source: :tags
  has_many :ordered_distinct_tags, -> { distinct.order(:name) }, through: :posts, source: :tags
  has_many :published_post_tags, -> { where(posts: { published: true }).order("tags.id") }, through: :posts, source: :tags
  has_many :categorizations
  has_many :categories, -> { order(:id) }, through: :categorizations
  has_many :videos
  has_many :video_tags, through: :videos, source: :tags
  has_many :special_post_comments, through: :special_posts, source: :comments
  has_many :hot_comments, -> { where("comments.score > 5") }, through: :posts, source: :comments
end

class Profile < ActiveRecord::Base
  belongs_to :author, inverse_of: :profile
end

class Post < ActiveRecord::Base
  belongs_to :author, inverse_of: :posts, optional: true
  has_many :comments, inverse_of: :post
  has_one :latest_comment, -> { order(id: :desc) }, class_name: "Comment"
  has_one :best_comment, -> { order(score: :desc, id: :asc) }, class_name: "Comment"
  has_many :taggings, as: :taggable
  has_many :tags, through: :taggings
  has_many :ordered_tags, -> { order("taggings.position", "tags.id") }, through: :taggings, source: :tag
  has_many :distinct_tags, -> { distinct }, through: :taggings, source: :tag
  has_one :first_tagging, -> { order(:position, :id) }, as: :taggable, class_name: "Tagging"
  has_one :first_tag, through: :first_tagging, source: :tag
end

class SpecialPost < Post
end

class Comment < ActiveRecord::Base
  default_scope { where(hidden: false) }
  belongs_to :post, inverse_of: :comments, counter_cache: true
  has_one :author, through: :post
  has_many :taggings, as: :taggable
end

class Video < ActiveRecord::Base
  belongs_to :author
  has_many :taggings, as: :taggable
  has_many :tags, through: :taggings
end

class Tag < ActiveRecord::Base
  has_many :taggings
  has_many :posts, through: :taggings, source: :taggable, source_type: "Post"
  has_many :videos, through: :taggings, source: :taggable, source_type: "Video"
  has_many :ordered_posts, -> { order(score: :desc, id: :asc) }, through: :taggings, source: :taggable, source_type: "Post"
  has_many :distinct_posts, -> { distinct }, through: :taggings, source: :taggable, source_type: "Post"
  has_many :post_authors, through: :posts, source: :author
  has_many :post_comments, through: :posts, source: :comments
  has_one :first_tagging, -> { order(:position, :id) }, class_name: "Tagging"
  has_one :first_tagged_post, through: :first_tagging, source: :taggable, source_type: "Post"
end

class Tagging < ActiveRecord::Base
  default_scope { order(:position, :id) }
  belongs_to :tag
  belongs_to :taggable, polymorphic: true
end

class Category < ActiveRecord::Base
  has_many :categorizations
  has_many :authors, -> { order(:id) }, through: :categorizations
end

class Categorization < ActiveRecord::Base
  default_scope { where(active: true) }
  belongs_to :author
  belongs_to :category
end

class Shop < ActiveRecord::Base
  self.primary_key = [:tenant_id, :id]
  has_many :orders, foreign_key: [:tenant_id, :shop_id], inverse_of: :shop
  has_many :line_items, through: :orders
  has_one :latest_order, -> { order(id: :desc) }, class_name: "Order", foreign_key: [:tenant_id, :shop_id]
  has_many :big_orders, -> { where("amount > 50").order(:id) }, class_name: "Order", foreign_key: [:tenant_id, :shop_id]
end

class Order < ActiveRecord::Base
  self.primary_key = [:tenant_id, :id]
  belongs_to :shop, foreign_key: [:tenant_id, :shop_id], inverse_of: :orders
  has_many :line_items, foreign_key: [:tenant_id, :order_id], inverse_of: :order
end

class LineItem < ActiveRecord::Base
  self.primary_key = [:tenant_id, :id]
  belongs_to :order, foreign_key: [:tenant_id, :order_id], inverse_of: :line_items
end

MODELS = [Org, Author, Profile, Post, Comment, Video, Tag, Tagging, Category, Categorization, Shop, Order, LineItem]

def seed
  r = Random.new(20261226)
  rows = Hash.new { |h, k| h[k] = [] }
  5.times { |i| rows[Org] << { id: i + 1, name: "org#{i + 1}" } }
  40.times { |i| rows[Author] << { id: i + 1, name: "a#{i + 1}", score: r.rand(0..5), org_id: r.rand < 0.85 ? r.rand(1..5) : nil } }
  pid = 0
  (1..40).each do |a|
    n = r.rand < 0.7 ? 1 : (r.rand < 0.3 ? 2 : 0)
    n.times { rows[Profile] << { id: (pid += 1), author_id: a, bio: "b#{pid}" } }
  end
  240.times do |i|
    rows[Post] << { id: i + 1, author_id: r.rand < 0.97 ? r.rand(1..36) : nil, title: "p#{i + 1}", score: r.rand(0..9),
      published: r.rand < 0.6, type: r.rand < 0.2 ? "SpecialPost" : nil, comments_count: 0 }
  end
  600.times { |i| rows[Comment] << { id: i + 1, post_id: r.rand(1..240), body: "c#{i + 1}", score: r.rand(0..9), hidden: r.rand < 0.2 } }
  50.times { |i| rows[Video] << { id: i + 1, author_id: r.rand(1..36), title: "v#{i + 1}" } }
  15.times { |i| rows[Tag] << { id: i + 1, name: "t#{format('%02d', r.rand(0..30))}-#{i + 1}" } }
  500.times do |i|
    video = r.rand < 0.3
    rows[Tagging] << { id: i + 1, tag_id: r.rand(1..15), taggable_type: video ? "Video" : "Post",
      taggable_id: video ? r.rand(1..50) : r.rand(1..240), position: r.rand(0..5) }
  end
  8.times { |i| rows[Category] << { id: i + 1, name: "cat#{i + 1}" } }
  120.times { |i| rows[Categorization] << { id: i + 1, author_id: r.rand(1..40), category_id: r.rand(1..8), active: r.rand < 0.7 } }
  (1..3).each { |t| (1..6).each { |s| rows[Shop] << { tenant_id: t, id: s, name: "s#{t}-#{s}" } } }
  oid = Hash.new(0)
  80.times do
    t = r.rand(1..3)
    rows[Order] << { tenant_id: t, id: (oid[t] += 1), shop_id: r.rand(1..6), amount: r.rand(1..100) }
  end
  lid = Hash.new(0)
  250.times do
    o = rows[Order].sample(random: r)
    rows[LineItem] << { tenant_id: o[:tenant_id], id: (lid[o[:tenant_id]] += 1), order_id: o[:id], qty: r.rand(1..9) }
  end
  rows.each { |model, list| model.insert_all!(list) }
  Post.find_each { |p| Post.where(id: p.id).update_all(comments_count: Comment.unscoped.where(post_id: p.id, hidden: false).count) }
end
seed
if ADAPTER == "pg"
  %w[orgs authors profiles posts comments videos tags taggings categories categorizations].each do |t|
    ActiveRecord::Base.connection.execute("SELECT setval('#{t}_id_seq', (SELECT MAX(id) FROM #{t}))")
  end
end
MODELS.each { |m| m.columns; m.reflect_on_all_associations }
# Fresh statistics before any case, so autovacuum doesn't change plans (and unordered row order) mid-run.
case ADAPTER
when "pg" then ActiveRecord::Base.connection.execute("ANALYZE")
when "mysql" then MODELS.map(&:table_name).uniq.each { |t| ActiveRecord::Base.connection.execute("ANALYZE TABLE #{t}") }
end

$queries = []
ActiveSupport::Notifications.subscribe("sql.active_record") do |_, _, _, _, p|
  next if p[:name] == "SCHEMA" || p[:sql] =~ /\A\s*(BEGIN|COMMIT|ROLLBACK|SAVEPOINT|RELEASE|SET )/i
  $queries << p[:sql].gsub(/\s+/, " ")
end

def rec(r)
  return "nil" if r.nil?
  return r.inspect unless r.is_a?(ActiveRecord::Base)
  s = "#{r.class.name}##{Array(r.id).join('-')}"
  s += "[#{r.attributes.keys.sort.join(',')}]" if r.attributes.size < r.class.column_names.size
  s += "!new" if r.new_record?
  s += "!ro" if r.readonly?
  s
end

# Reads a loaded tree through the public readers. "?" marks an association that was not loaded before reading;
# "^" marks a child whose inverse association points back at the very owner object.
def walk(record, path)
  case path
  when Symbol, String
    walk(record, { path => [] })
  when Array
    path.map { |p| walk(record, p) }.join(" ")
  when Hash
    path.map do |name, sub|
      assoc = record.association(name)
      loaded = assoc.loaded? ? "" : "?"
      target = record.public_send(name)
      inverse = assoc.reflection.inverse_of
      back = ->(child) { inverse && child.association(inverse.name).loaded? && child.association(inverse.name).target.equal?(record) ? "^" : "" }
      if assoc.reflection.collection?
        "#{name}#{loaded}=[" + target.to_a.map { |c| rec(c) + back.(c) + (Array(sub).empty? ? "" : "{#{walk(c, sub)}}") }.join(",") + "]"
      else
        "#{name}#{loaded}=" + rec(target) + (target ? back.(target) : "") + (target && !Array(sub).empty? ? "{#{walk(target, sub)}}" : "")
      end
    end.join(" ")
  end
end

$out = File.open("#{OUT}.tsv", "w")
$sql = File.open("#{OUT}.sql", "w")
$alloc = File.open("#{OUT}.alloc", "w")

def run_case(name, measure: false)
  $queries.clear; $deprecations.clear
  result = begin
    yield
  rescue => e
    "!#{e.class}: #{e.message.lines.first.to_s.strip[0, 200]}"
  end
  qs = $queries.dup
  line = "#{name}\t#{result}\tq=#{qs.size}"
  line += "\tdep=#{$deprecations.uniq.join(' | ')}" unless $deprecations.empty?
  $out.puts line
  $sql.puts "#{name}\t#{qs.join(' ;; ')}"
  if measure && !result.to_s.start_with?("!")
    GC.disable
    before = GC.stat(:total_allocated_objects)
    begin; yield; rescue; end
    $alloc.puts "#{name}\t#{GC.stat(:total_allocated_objects) - before}"
    GC.enable
  end
end

# Loads owners with a strategy, then reads the tree; prints the owners and tree, the queries of each phase.
def tree_case(name, base, path, strategy)
  run_case(name, measure: ADAPTER == "sqlite") do
    first = path.is_a?(Hash) ? path.keys.first : Array(path).map { |p| p.is_a?(Hash) ? p.keys.first : p }.first
    rel = case strategy
      when :lazy then base
      when :preload then base.preload(path)
      when :includes then base.includes(path)
      when :eager_load then base.eager_load(path)
      when :includes_joins then base.includes(path).joins(first)
      when :preload_joins then base.preload(path).joins(first).distinct
      when :includes_left_joins then base.includes(path).left_joins(first)
    end
    owners = rel.to_a
    q1 = $queries.size
    tree = owners.map { |o| "#{rec(o)}{#{walk(o, path)}}" }.join(" ")
    "#{tree}\tload=#{q1} read=#{$queries.size - q1}"
  end
end

# targeted.rb loads this file for the schema, models, seed and helpers, and runs its own cases.
return if ENV["ASSOC_SETUP_ONLY"]

STRATEGIES = %i[lazy preload includes eager_load includes_joins preload_joins includes_left_joins]

PATHS = {
  Author => [:profile, :latest_profile, :posts, :posts_by_score, :published_posts, :top3_posts, :posts_after_first,
    :post_titles, :top_post, :latest_post, :tie_post, :any_published, :second_post, :latest_published, :special_posts,
    :latest_special, :comments, :ordered_comments, :limited_comments, :top_post_comments, :top_post_best_comment,
    :latest_post_latest_comment, :post_tags, :distinct_post_tags, :ordered_distinct_tags, :published_post_tags,
    :categories, :video_tags, :special_post_comments, :hot_comments, :org,
    { posts: :comments }, { posts: :tags }, { posts: [:latest_comment, :tags] }, { top_post: :comments },
    { top_post: :best_comment }, { latest_post: :first_tag }, { comments: :post }, { categories: :authors },
    { post_tags: :posts }, [:top_post, :latest_post, :posts], [:posts, :top3_posts], [:comments, :ordered_comments],
    [:post_tags, :distinct_post_tags], { org: :top_author }, [:top_post, { posts: :comments }],
    { posts_by_score: { comments: :post } }, [:latest_post, :latest_published, :second_post]],
  Post => [:comments, :latest_comment, :best_comment, :tags, :ordered_tags, :distinct_tags, :author, :first_tagging,
    :first_tag, { author: :top_post }, { tags: :posts }, { comments: :author }, [:tags, :ordered_tags]],
  Tag => [:posts, :videos, :ordered_posts, :distinct_posts, :post_authors, :post_comments, :first_tagging,
    :first_tagged_post, { taggings: :taggable }, [:taggings, :posts], [:posts, :ordered_posts]],
  Org => [:posts, :comments, :top_author, { authors: :top_post }, { authors: [:posts, :latest_post] }],
  Shop => [:orders, :line_items, :latest_order, :big_orders, { orders: :line_items }, [:latest_order, :orders]],
  Order => [:shop, :line_items, { shop: :latest_order }],
  Category => [:authors, { authors: :top_post }],
  Comment => [:author, :post, { post: :author }],
}

BASES = {
  Author => { all: -> { Author.order(:id) }, page: -> { Author.order(:id).limit(5).offset(3) },
    some: -> { Author.where(id: [1, 2, 5, 8, 13, 21, 34, 37, 40]).order(id: :desc) } },
  Post => { all: -> { Post.order(:id) }, page: -> { Post.order(:id).limit(6).offset(10) },
    some: -> { Post.where(id: (1..240).step(17).to_a).order(id: :desc) } },
  Tag => { all: -> { Tag.order(:id) }, page: -> { Tag.order(:id).limit(4).offset(2) } },
  Org => { all: -> { Org.order(:id) }, page: -> { Org.order(:id).limit(2).offset(1) } },
  Shop => { all: -> { Shop.order(:tenant_id, :id) }, page: -> { Shop.order(:tenant_id, :id).limit(4).offset(3) } },
  Order => { all: -> { Order.order(:tenant_id, :id) }, some: -> { Order.where(tenant_id: 2).order(id: :desc).limit(10) } },
  Category => { all: -> { Category.order(:id) } },
  Comment => { all: -> { Comment.order(:id).limit(60) } },
}

PATHS.each do |model, paths|
  paths.each do |path|
    BASES[model].each do |bname, base|
      STRATEGIES.each do |s|
        tree_case("tree #{model.name}.#{bname} #{path.inspect} #{s}", base.call, path, s)
      end
    end
  end
end

# Association readers and query methods on single owners.
OWNER_IDS = [1, 2, 3, 7, 36, 37]
METHODS = {
  "posts.count" => ->(a) { a.posts.count }, "posts.size" => ->(a) { a.posts.size },
  "posts.empty?" => ->(a) { a.posts.empty? }, "posts.first" => ->(a) { rec(a.posts.first) },
  "posts.last" => ->(a) { rec(a.posts.last) }, "posts.take" => ->(a) { rec(a.posts.order(:id).take) },
  "posts.ids" => ->(a) { a.posts.ids.sort }, "posts.where" => ->(a) { a.posts.where(published: true).order(:id).map(&:id) },
  "posts.exists?" => ->(a) { a.posts.exists?(score: 9) },
  "top3_posts.to_a" => ->(a) { a.top3_posts.map(&:id) }, "top3_posts.count" => ->(a) { a.top3_posts.count },
  "top3_posts.size" => ->(a) { a.top3_posts.size }, "top3_posts.first" => ->(a) { rec(a.top3_posts.first) },
  "top3_posts.last" => ->(a) { rec(a.top3_posts.last) }, "top3_posts.pluck" => ->(a) { a.top3_posts.pluck(:id) },
  "posts_after_first" => ->(a) { a.posts_after_first.map(&:id) }, "posts_after_first.count" => ->(a) { a.posts_after_first.count },
  "post_titles" => ->(a) { a.post_titles.map { |p| rec(p) } },
  "top_post" => ->(a) { rec(a.top_post) }, "latest_post" => ->(a) { rec(a.latest_post) },
  "second_post" => ->(a) { rec(a.second_post) }, "latest_published" => ->(a) { rec(a.latest_published) },
  "latest_special" => ->(a) { rec(a.latest_special) }, "profile" => ->(a) { rec(a.latest_profile) },
  "top_post reload" => ->(a) { a.top_post; a.reload_top_post.then { |p| rec(p) } },
  "comments.count" => ->(a) { a.comments.count }, "comments.sum" => ->(a) { a.comments.sum(:score) },
  "comments.size" => ->(a) { a.comments.size }, "ordered_comments.first2" => ->(a) { a.ordered_comments.first(2).map(&:id) },
  "ordered_comments.last" => ->(a) { rec(a.ordered_comments.last) },
  "limited_comments" => ->(a) { a.limited_comments.map(&:id) }, "limited_comments.count" => ->(a) { a.limited_comments.count },
  "limited_comments.size" => ->(a) { a.limited_comments.size },
  "top_post_comments" => ->(a) { a.top_post_comments.map(&:id) },
  "top_post_best_comment" => ->(a) { rec(a.top_post_best_comment) },
  "latest_post_latest_comment" => ->(a) { rec(a.latest_post_latest_comment) },
  "post_tags.count" => ->(a) { a.post_tags.count }, "post_tags.ids" => ->(a) { a.post_tags.map(&:id).sort },
  "distinct_post_tags.count" => ->(a) { a.distinct_post_tags.count }, "distinct_post_tags.size" => ->(a) { a.distinct_post_tags.size },
  "distinct_post_tags.to_a" => ->(a) { a.distinct_post_tags.map(&:id).sort },
  "ordered_distinct_tags" => ->(a) { a.ordered_distinct_tags.map(&:id) },
  "published_post_tags" => ->(a) { a.published_post_tags.map(&:id) },
  "categories" => ->(a) { a.categories.map(&:id) }, "categories.count" => ->(a) { a.categories.count },
  "categories.pluck" => ->(a) { a.categories.pluck(:name) },
  "video_tags.count" => ->(a) { a.video_tags.count }, "hot_comments" => ->(a) { a.hot_comments.order(:id).map(&:id) },
  "special_post_comments.count" => ->(a) { a.special_post_comments.count },
  "comments.find" => ->(a) { rec(a.comments.find(a.comments.minimum(:id) || 0)) },
  "post_tags.where" => ->(a) { a.post_tags.where("tags.id > 5").order("tags.id").map(&:id) },
  "posts inverse" => ->(a) { a.posts.map { |p| p.author.equal?(a) }.uniq },
  "profile inverse" => ->(a) { p = a.profile; p && p.author.equal?(a) },
}
OWNER_IDS.each do |id|
  METHODS.each { |mname, fn| run_case("method Author##{id} #{mname}") { fn.call(Author.find(id)) } }
end
Tag.order(:id).limit(5).each do |t|
  { "posts" => -> { t.posts.map(&:id).sort }, "posts.count" => -> { t.posts.count }, "distinct_posts.count" => -> { t.distinct_posts.count },
    "ordered_posts" => -> { t.ordered_posts.map(&:id) }, "post_authors.count" => -> { t.post_authors.count },
    "first_tagged_post" => -> { rec(t.first_tagged_post) }, "videos.ids" => -> { t.videos.map(&:id).sort },
    "post_comments.count" => -> { t.post_comments.count } }.each { |m, fn| run_case("method Tag##{t.id} #{m}") { fn.call } }
end
Shop.order(:tenant_id, :id).limit(6).each do |s|
  { "orders" => -> { s.orders.order(:id).map { |o| rec(o) } }, "orders.count" => -> { s.orders.count },
    "line_items.count" => -> { s.line_items.count }, "line_items" => -> { s.line_items.order(:id).map { |l| rec(l) } },
    "latest_order" => -> { rec(s.latest_order) }, "big_orders" => -> { s.big_orders.map { |o| rec(o) } },
    "orders inverse" => -> { s.orders.map { |o| o.shop.equal?(s) }.uniq } }.each { |m, fn| run_case("method Shop##{s.id.join('-')} #{m}") { fn.call } }
end

# Joins, where on associations, eager loading with conditions, pagination.
q = ->(r) { r.map { |x| rec(x) }.join(",") }
QUERIES = {
  "joins posts published distinct" => -> { Author.joins(:posts).where(posts: { published: true }).distinct.order(:id).pluck(:id) },
  "joins top_post" => -> { Author.joins(:top_post).order(:id).pluck(:id, "posts.id") },
  "left_joins top_post" => -> { Author.left_joins(:top_post).order(:id, "posts.id").pluck(:id, "posts.id") },
  "where.associated top_post" => -> { Author.where.associated(:top_post).order(:id).pluck(:id) },
  "where.missing posts" => -> { Author.where.missing(:posts).order(:id).pluck(:id) },
  "where.missing profile" => -> { Author.where.missing(:profile).order(:id).pluck(:id) },
  "joins post_tags group count" => -> { Author.joins(:post_tags).group(:id).order(:id).count.to_a },
  "joins distinct_post_tags group count" => -> { Author.joins(:distinct_post_tags).group(:id).order(:id).count.to_a },
  "joins comments group count" => -> { Author.joins(:comments).group(:id).order(:id).count.to_a },
  "joins categories group count" => -> { Author.joins(:categories).group(:id).order(:id).count.to_a },
  "eager_load posts where published" => -> { Author.eager_load(:posts).where(posts: { published: true }).order(:id, "posts.id").map { |a| [a.id, a.posts.map(&:id)] } },
  "includes posts references where" => -> { Author.includes(:posts).where("posts.score > 7").references(:posts).order(:id, "posts.id").map { |a| [a.id, a.posts.map(&:id)] } },
  "eager_load posts order limit" => -> { Author.eager_load(:posts).order("posts.score DESC", "posts.id", :id).limit(5).map { |a| [a.id, a.posts.map(&:id)] } },
  "eager_load posts limit offset" => -> { Author.eager_load(:posts).order(:id).limit(4).offset(4).map { |a| [a.id, a.posts.map(&:id).sort] } },
  "eager_load top3 where" => -> { Author.eager_load(:top3_posts).where(id: [1, 2, 3]).order(:id).map { |a| [a.id, a.top3_posts.map(&:id).sort] } },
  "eager_load top_post where" => -> { Author.eager_load(:top_post).where(id: 1..10).order(:id).map { |a| [a.id, a.top_post&.id] } },
  "eager_load top_post where post" => -> { Author.eager_load(:top_post).where(posts: { published: true }).order(:id).map { |a| [a.id, a.top_post&.id] } },
  "eager_load latest_post count" => -> { Author.eager_load(:latest_post).count },
  "eager_load posts count" => -> { Author.eager_load(:posts).count },
  "eager_load posts distinct count" => -> { Author.eager_load(:posts).distinct.count },
  "includes posts joins where" => -> { Author.includes(:posts).joins(:posts).where(posts: { score: 9 }).order(:id, "posts.id").map { |a| [a.id, a.posts.map(&:id)] } },
  "includes comments joins posts" => -> { Author.includes(:comments).joins(:posts).where(posts: { published: false }).distinct.order(:id).map { |a| [a.id, a.comments.map(&:id).sort] } },
  "preload posts where via joins" => -> { Author.preload(:posts).joins(:posts).where(posts: { score: 0 }).distinct.order(:id).map { |a| [a.id, a.posts.map(&:id).sort] } },
  "merge" => -> { Post.joins(:author).merge(Author.where(score: 5)).order(:id).pluck(:id) },
  "Tag joins posts" => -> { Tag.joins(:posts).group(:id).order(:id).count.to_a },
  "Tag joins posts where" => -> { Tag.joins(:posts).where(posts: { published: true }).distinct.order(:id).pluck(:id) },
  "Tag eager_load posts where" => -> { Tag.eager_load(:posts).where(posts: { score: 9 }).order(:id, "posts.id").map { |t| [t.id, t.posts.map(&:id)] } },
  "Tag left_joins videos count" => -> { Tag.left_joins(:videos).group(:id).order(:id).count.to_a },
  "Post where.associated author" => -> { Post.where.associated(:author).count },
  "Post eager_load tags taggings" => -> { Post.eager_load(:tags, :taggings).where(id: 1..20).order(:id).map { |p| [p.id, p.tags.map(&:id).sort, p.taggings.map(&:id).sort] } },
  "Post eager_load ordered_tags" => -> { Post.eager_load(:ordered_tags).where(id: 1..20).order(:id).map { |p| [p.id, p.ordered_tags.map(&:id)] } },
  "Org eager_load comments" => -> { Org.eager_load(:comments).order(:id).map { |o| [o.id, o.comments.map(&:id).sort] } },
  "Shop joins orders" => -> { Shop.joins(:orders).group(:tenant_id, :id).order(:tenant_id, :id).count.to_a },
  "Shop eager_load line_items" => -> { Shop.eager_load(:line_items).order(:tenant_id, :id).map { |s| [s.id, s.line_items.map(&:id).sort] } },
  "Shop where.missing orders" => -> { Shop.where.missing(:orders).order(:tenant_id, :id).pluck(:tenant_id, :id) },
  "Order joins shop where" => -> { Order.joins(:shop).where(shops: { name: "s2-3" }).order(:tenant_id, :id).pluck(:tenant_id, :id) },
  "find_each eager_load profile" => -> { a = []; Author.eager_load(:profile).find_each(batch_size: 7) { |x| a << x.id }; a },
  "find_each eager_load posts" => -> { a = []; Author.eager_load(:posts).find_each(batch_size: 5) { |x| a << [x.id, x.posts.size] }; a },
  "in_batches preload" => -> { Author.preload(:top_post).in_batches(of: 9).flat_map { |b| b.map { |x| [x.id, x.top_post&.id] } } },
  "strict_loading preload nested" => -> { Author.strict_loading.preload(:comments, comments: :post).order(:id).limit(5).map { |a| [a.id, a.comments.map { |c| c.post.id }] } },
  "strict_loading top_post" => -> { Author.strict_loading.order(:id).first.top_post&.id },
  "pluck through" => -> { Author.where(id: 1..5).joins(:comments).order("comments.id").pluck("comments.id") },
  "select owner key missing" => -> { Author.select(:name).preload(:posts).order(:name).limit(3).map { |a| a.posts.size } },
  "preload after select" => -> { Author.select(:id).preload(:top_post).order(:id).limit(4).map { |a| [a.id, rec(a.top_post)] } },
  "includes polymorphic" => -> { Tagging.unscoped.includes(:taggable).order(:id).limit(30).map { |t| rec(t.taggable) } },
  "eager_load polymorphic" => -> { Tagging.unscoped.eager_load(:taggable).limit(3).to_a.size },
  "readonly preload" => -> { Author.preload(:hot_comments).readonly.order(:id).limit(3).map { |a| a.hot_comments.map { |c| rec(c) } } },
  "extending owner none" => -> { Author.none.preload(:posts).to_a.size },
  "association scope merge" => -> { Author.find(1).posts.merge(Post.where(published: true)).order(:id).pluck(:id) },
  "or on association" => -> { Author.find(2).posts.where(score: 1).or(Author.find(2).posts.where(score: 2)).order(:id).pluck(:id) },
}
QUERIES.each { |n, fn| run_case("query #{n}") { r = fn.call; r.is_a?(Array) ? r.inspect : rec(r) } }

# Writes, each rolled back: the DB rows and the in-memory association afterwards.
WRITES = {
  "new author built posts through tags" => -> { a = Author.new; p = a.posts.build(title: "x"); p.taggings.build(tag: Tag.first); [a.post_tags.map { |t| rec(t) }, a.posts.size] },
  "new author built comments" => -> { a = Author.new; a.posts.build.comments.build(body: "y"); a.comments.map { |c| rec(c) } },
  "new post tags built" => -> { p = Post.new; p.taggings.build(tag: Tag.find(2)); [p.tags.map { |t| rec(t) }, p.distinct_tags.size] },
  "new post first_tag" => -> { p = Post.new; p.taggings.build(tag: Tag.find(3), position: 0); rec(p.first_tag) },
  "categories <<" => -> { a = Author.find(1); a.categories << Category.find(8); [a.categories.reload.map(&:id), Categorization.unscoped.where(author_id: 1, category_id: 8).pluck(:active)] },
  "tag posts <<" => -> { t = Tag.find(1); t.posts << Post.find(5); Tagging.unscoped.where(tag_id: 1, taggable_id: 5).pluck(:taggable_type) },
  "tag posts destroy" => -> { t = Tag.find(4); p = t.posts.first; t.posts.destroy(p) if p; [t.posts.reload.size, Tagging.unscoped.where(tag_id: 4).count] },
  "categories delete" => -> { a = Author.find(3); c = a.categories.first; a.categories.delete(c) if c; [a.categories.reload.map(&:id), Categorization.unscoped.where(author_id: 3).count] },
  "post comments create counter" => -> { p = Post.find(7); p.comments.create!(body: "z", hidden: false); [Post.find(7).comments_count, p.comments.size] },
  "post comments destroy counter" => -> { p = Post.find(8); c = p.comments.first; c&.destroy; [Post.find(8).comments_count, p.comments.reload.size] },
  "has_one replace" => -> { a = Author.find(4); old = a.profile; a.profile = Profile.new(bio: "n"); [Profile.where(author_id: 4).count, Profile.where(author_id: nil).count, old&.reload&.author_id] },
  "belongs_to change clears has_one inverse" => -> { a1 = Author.find(5); p = a1.profile || a1.create_profile!(bio: "q"); p.author = Author.find(6); [rec(a1.profile), rec(p.author)] },
  "assign posts ids" => -> { a = Author.find(37); a.post_ids = [1, 2]; [Post.where(author_id: 37).pluck(:id).sort, a.posts.size] },
  "shop orders create" => -> { s = Shop.find([2, 3]); o = s.orders.create!(id: 999, amount: 5); [rec(o), Order.where(tenant_id: 2, id: 999).pluck(:shop_id)] },
  "shop orders build save" => -> { s = Shop.find([1, 1]); s.orders.build(id: 998, amount: 1); s.save!; Order.where(id: 998).pluck(:tenant_id, :shop_id) },
  "line_item order change" => -> { l = LineItem.find([1, 1]); l.order = Order.find([1, 2]); l.save!; LineItem.find([1, 1]).order_id },
  "destroy author dependent none" => -> { a = Author.find(38); a.destroy; Author.exists?(38) },
  "autosave nested through" => -> { a = Author.find(9); a.posts.first&.title = "changed"; a.save!; a.posts.first && Post.find(a.posts.first.id).title },
  "collection << new through" => -> { a = Author.find(10); t = a.post_tags.to_a.size; begin; a.post_tags << Tag.find(1); rescue => e; e.class.name; end },
  "insert_all reset" => -> { a = Author.find(11); a.posts.to_a; a.posts.insert_all([{ title: "ia", score: 1, published: true }]); [a.posts.loaded?, a.posts.size] },
}
WRITES.each do |n, fn|
  run_case("write #{n}") do
    v = nil
    ActiveRecord::Base.transaction(requires_new: true) { v = fn.call.inspect; raise ActiveRecord::Rollback }
    v
  end
end

$out.close; $sql.close; $alloc.close
puts "#{TREE} #{ADAPTER} #{CONFIG}: #{File.foreach("#{OUT}.tsv").count} cases, Rails #{ActiveRecord.version}, Ruby #{RUBY_VERSION}"
