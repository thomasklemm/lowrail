# Targeted association cases for main's newest changes (statement cache decisions, through joins, owner keys,
# select, inverses, counter caches, join records from through scopes, new owners, key routing).
#   TREE=81|main ruby targeted.rb sqlite|pg|mysql OUT_PREFIX
ENV["ASSOC_SETUP_ONLY"] = "1"
ADAPTER, OUT, CONFIG = ARGV[0], ARGV[1], "targeted"
load File.join(__dir__, "harness.rb")

ActiveRecord::Schema.define do
  drop_table :notes, if_exists: true
  create_table(:notes) { |t| t.string :author_ref; t.string :body; t.integer :tag_id }
  add_column :tags, :taggings_count, :integer, default: 0, null: false
  add_column :authors, :posts_count, :integer
end

module Current
  singleton_class.attr_accessor :flag
end
Current.flag = true

class Tag
  has_many :notes
end

class Author
  has_many :notes, foreign_key: :author_ref
  has_many :note_tags, through: :notes, source: :tag
  has_many :posts_by_title, primary_key: :name, foreign_key: :title, class_name: "Post"
  has_many :cat1_categorizations, -> { joins(:category).where(categories: { name: "cat1" }) }, class_name: "Categorization"
  has_many :cat1_categories, through: :cat1_categorizations, source: :category
  has_many :cat_str_categorizations, -> { joins(:category).where("categories.name IN ('cat2', 'cat3')") }, class_name: "Categorization"
  has_many :cat_str_categories, through: :cat_str_categorizations, source: :category
  has_many :hash_join_categorizations, -> { joins(category: :categorizations).distinct }, class_name: "Categorization"
  has_many :hash_join_categories, through: :hash_join_categorizations, source: :category
  has_many :active_categorizations, -> { where(active: true) }, class_name: "Categorization"
  has_many :active_scoped_categories, -> { where(categorizations: { active: true }) }, through: :categorizations, source: :category
  has_many :array_scoped_categories, -> { where(categorizations: { active: [true] }) }, through: :categorizations, source: :category
  has_many :flag_categorizations, -> { where(active: Current.flag) }, class_name: "Categorization"
  has_many :flag_categories, through: :flag_categorizations, source: :category
  has_many :string_join_posts, -> { joins("INNER JOIN comments jc ON jc.post_id = posts.id").distinct }, class_name: "Post"
  has_many :post_comment_authors, through: :comments, source: :author
  has_many :counted_posts, class_name: "Post", counter_cache: :posts_count
end

class FlagCategorization < ActiveRecord::Base
  self.table_name = "categorizations"
  default_scope { where(active: Current.flag) }
  belongs_to :category
end

class Category
  has_many :flag_categorizations
end

class Author
  has_many :flag_default_categorizations, class_name: "FlagCategorization"
  has_many :flag_default_categories, through: :flag_default_categorizations, source: :category
end

class Note < ActiveRecord::Base
  belongs_to :author, foreign_key: :author_ref, optional: true
  belongs_to :tag, optional: true
end

class Tagging
  belongs_to :counted_tag, class_name: "Tag", foreign_key: :tag_id, counter_cache: :taggings_count
end

class Post
  has_many :counted_taggings, -> { unscope(:order) }, class_name: "Tagging", as: :taggable
  has_many :counted_tags, through: :counted_taggings, source: :counted_tag
end

Note.insert_all!((1..60).map { |i| { id: i, author_ref: ((i * 7) % 40 + 1).to_s, body: "n#{i}", tag_id: (i % 15) + 1 } })
Tag.find_each { |t| Tag.where(id: t.id).update_all(taggings_count: Tagging.unscoped.where(tag_id: t.id).count) }
Post.where(id: [3, 4]).update_all(title: "a3")
Author.where(id: 1..20).update_all(posts_count: 0) # stale counter cache: 0 although they have posts
ActiveRecord::Base.connection.execute("SELECT setval('notes_id_seq', 60)") if ADAPTER == "pg"
[Note, Tag, Author, Post].each(&:reset_column_information)
ActiveRecord::Base.connection.execute("ANALYZE") if ADAPTER == "pg"

ids = ->(r) { r.map { |x| Array(x.id).join("-") } }
t = {}
# Statement cache and scoping.
t["unscoped block lazy"] = -> { Comment.unscoped { Post.find(3).comments.map(&:id).sort } }
t["unscoped block after cached load"] = -> { Post.find(4).comments.to_a; Comment.unscoped { Post.find(4).comments.map(&:id).sort } }
t["unscoped block then normal"] = -> { a = Comment.unscoped { Post.find(5).comments.map(&:id).sort }; [a, Post.find(5).comments.map(&:id).sort] }
t["unscoped block through"] = -> { Comment.unscoped { Author.find(2).comments.map(&:id).sort } }
t["unscoped block has_one"] = -> { Comment.unscoped { rec(Post.find(6).latest_comment) } }
t["scoping all_queries lazy"] = -> { Post.where(published: true).scoping(all_queries: true) { Author.find(1).posts.map(&:id).sort } }
t["scoping lazy"] = -> { Post.where(published: true).scoping { Author.find(1).posts.map(&:id).sort } }
t["scoping all_queries has_one"] = -> { Post.where(published: false).scoping(all_queries: true) { rec(Author.find(1).top_post) } }
t["scoping all_queries through"] = -> { Comment.where("comments.score > 6").scoping(all_queries: true) { Author.find(1).comments.map(&:id).sort } }
t["scoping all_queries preload"] = -> { Post.where(published: true).scoping(all_queries: true) { Author.preload(:posts).where(id: 1..3).order(:id).map { |a| ids.(a.posts).sort } } }
t["scoping eager_load in current scope"] = -> { Post.eager_load(:comments).scoping(all_queries: true) { Author.find(2).posts.map { |p| [p.id, p.association(:comments).loaded?] } } }
t["Current flag default scope"] = -> { r = []; [true, false, true].each { |f| Current.flag = f; r << Author.find(3).flag_default_categories.map(&:id).sort }; Current.flag = true; r }
t["Current flag through scope"] = -> { r = []; [true, false].each { |f| Current.flag = f; r << Author.find(3).flag_categories.map(&:id).sort }; Current.flag = true; r }
t["Current flag has_many default scope"] = -> { r = []; [true, false].each { |f| Current.flag = f; r << Author.find(4).flag_default_categorizations.map(&:id).sort }; Current.flag = true; r }
t["Current flag preload default scope"] = -> { r = []; [true, false].each { |f| Current.flag = f; r << Author.preload(:flag_default_categories).find(3).flag_default_categories.map(&:id).sort }; Current.flag = true; r }
t["reader twice different owners"] = -> { [Author.find(5).categories.map(&:id), Author.find(6).categories.map(&:id)] }
# Through scopes that join the source.
%i[cat1_categories cat_str_categories hash_join_categories active_scoped_categories array_scoped_categories note_tags post_comment_authors].each do |name|
  t["#{name} lazy"] = -> { Author.order(:id).limit(15).map { |a| ids.(a.public_send(name)).sort } }
  t["#{name} preload"] = -> { Author.preload(name).order(:id).limit(15).map { |a| ids.(a.public_send(name)).sort } }
  t["#{name} eager_load"] = -> { Author.eager_load(name).order(:id).limit(15).map { |a| ids.(a.public_send(name)).sort } }
  t["#{name} joins"] = -> { Author.joins(name).order(:id).distinct.pluck(:id) }
  t["#{name} left_joins count"] = -> { Author.left_joins(name).group(:id).order(:id).count.to_a }
  t["#{name} where.associated"] = -> { Author.where.associated(name).order(:id).distinct.pluck(:id) }
  t["#{name} count"] = -> { Author.order(:id).limit(15).map { |a| a.public_send(name).count } }
end
t["cat1 joins with categories joined"] = -> { Author.joins(:cat1_categories, :categories).order(:id).distinct.pluck(:id) }
t["cat1 eager_load with categories"] = -> { Author.eager_load(:cat1_categories, :categories).order(:id).limit(10).map { |a| [ids.(a.cat1_categories).sort, ids.(a.categories).sort] } }
t["cat1 where on joined categories"] = -> { Author.joins(:cat1_categories).where(categories: { id: [1, 2] }).order(:id).distinct.pluck(:id) }
t["string join posts"] = -> { Author.order(:id).limit(8).map { |a| ids.(a.string_join_posts).sort } }
t["string join posts preload"] = -> { Author.preload(:string_join_posts).order(:id).limit(8).map { |a| ids.(a.string_join_posts).sort } }
t["string join posts includes joins"] = -> { Author.includes(:string_join_posts).joins(:posts).where(posts: { published: true }).order(:id).distinct.limit(8).map { |a| ids.(a.string_join_posts).sort } }
t["includes joins string"] = -> { Author.includes(:posts).joins("INNER JOIN profiles ON profiles.author_id = authors.id").order(:id).map { |a| [a.id, ids.(a.posts).sort] } }
t["includes references string join"] = -> { Author.includes(:posts).joins("LEFT JOIN videos ON videos.author_id = authors.id").where("videos.id IS NULL").references(:posts).order(:id).map { |a| [a.id, ids.(a.posts).sort] } }
# Keys: string foreign key to integer key, non-id primary key, selects that leave out keys.
t["notes preload string fk"] = -> { Author.preload(:notes).order(:id).limit(10).map { |a| ids.(a.notes).sort } }
t["notes eager_load string fk"] = -> { Author.eager_load(:notes).order(:id).limit(10).map { |a| ids.(a.notes).sort } }
t["note author preload"] = -> { Note.preload(:author).order(:id).limit(10).map { |n| rec(n.author) } }
t["posts_by_title"] = -> { Author.where(name: %w[a3 a5]).order(:id).map { |a| ids.(a.posts_by_title).sort } }
t["posts_by_title preload"] = -> { Author.preload(:posts_by_title).where(name: %w[a3 a5]).order(:id).map { |a| ids.(a.posts_by_title).sort } }
t["select without fk belongs_to"] = -> { p = Post.select(:id, :title).find(3); begin; rec(p.author); rescue => e; e.class.name; end }
t["select without pk has_many"] = -> { a = Author.select(:name).find_by(name: "a2"); begin; ids.(a.posts); rescue => e; e.class.name; end }
t["select alias preload"] = -> { Author.select("authors.*, 1 AS one").preload(:top_post).order(:id).limit(3).map { |a| [a.one, rec(a.top_post)] } }
t["preload has_one select scope"] = -> { Author.preload(:latest_post).select(:id, :name).order(:id).limit(3).map { |a| rec(a.latest_post) } }
t["preload through select expr"] = -> { Author.preload(:post_titles).order(:id).limit(3).map { |a| a.post_titles.map(&:title) } }
# Inverses.
t["belongs_to sets has_one inverse"] = -> { p = Profile.order(:id).first; a = p.author; [a.association(:profile).loaded?, rec(a.profile)] }
t["has_one inverse two profiles"] = -> { ps = Profile.where(author_id: Profile.group(:author_id).having("COUNT(*) > 1").select(:author_id)).order(id: :desc); p = ps.first; p ? [rec(p), rec(p.author.profile), p.author.association(:profile).loaded?] : :none }
t["reassign then read old has_one"] = -> { a = Author.find(9); a2 = Author.find(10); p = a.profile; p ? (p.author = a2; [rec(a.profile), rec(a2.profile)]) : :none }
t["reassign unloaded inverse"] = -> { a = Author.find(11); p = Profile.find_by(author_id: 12); p ? (p.author = a; p.save!; a2 = Author.find(12); [rec(a.profile), rec(a2.profile)]) : :none }
t["inverse after preload"] = -> { Author.preload(:posts).order(:id).limit(3).flat_map { |a| a.posts.map { |p| p.association(:author).loaded? && p.author.equal?(a) } }.uniq }
t["inverse after eager_load"] = -> { Author.eager_load(:posts).order(:id).limit(3).flat_map { |a| a.posts.map { |p| p.association(:author).loaded? && p.author.equal?(a) } }.uniq }
t["inverse composite after preload"] = -> { Shop.preload(:orders).order(:tenant_id, :id).limit(4).flat_map { |s| s.orders.map { |o| o.association(:shop).loaded? && o.shop.equal?(s) } }.uniq }
t["has_one through inverse"] = -> { a = Author.find(1); c = a.top_post_best_comment; c && c.association(:post).loaded? }
# Counter caches.
t["stale counter 0 size"] = -> { a = Author.find(2); [a.counted_posts.size, ids.(a.counted_posts).size, a.counted_posts.loaded?] }
t["stale counter 0 empty?"] = -> { a = Author.find(3); [a.counted_posts.empty?, a.counted_posts.first&.id, a.counted_posts.to_a.size] }
t["stale counter any?"] = -> { a = Author.find(4); [a.counted_posts.any?, a.counted_posts.count, a.counted_posts.to_a.size] }
t["through delete untagged keeps counter"] = -> { tg = Tag.find(1); post = Post.where.not(id: Tagging.unscoped.where(tag_id: 1, taggable_type: "Post").select(:taggable_id)).first; before = tg.reload.taggings_count; p2 = post.counted_tags.to_a; post.counted_tags.delete(tg); [before, tg.reload.taggings_count, p2.size] }
t["through delete tagged decrements"] = -> { tagging = Tagging.unscoped.find_by(taggable_type: "Post"); post = Post.find(tagging.taggable_id); tg = Tag.find(tagging.tag_id); before = tg.taggings_count; post.counted_tags.delete(tg); [before - tg.reload.taggings_count, Tagging.unscoped.where(tag_id: tg.id, taggable_id: post.id, taggable_type: "Post").count] }
# Join records from through scopes.
t["<< through hash scope"] = -> { a = Author.find(13); a.active_scoped_categories << Category.find(7); Categorization.unscoped.where(author_id: 13, category_id: 7).pluck(:active).sort_by(&:to_s) }
t["<< through array scope"] = -> { a = Author.find(14); begin; a.array_scoped_categories << Category.find(6); Categorization.unscoped.where(author_id: 14, category_id: 6).pluck(:active).map(&:inspect).sort; rescue => e; e.class.name; end }
t["<< through joined scope"] = -> { a = Author.find(15); begin; a.cat1_categories << Category.find(5); Categorization.unscoped.where(author_id: 15, category_id: 5).count; rescue => e; e.class.name; end }
t["build through hash scope"] = -> { a = Author.find(16); c = a.active_scoped_categories.build(name: "new"); a.save!; [c.persisted?, Categorization.unscoped.where(author_id: 16, category_id: c.id).pluck(:active)] }
t["create through flag scope"] = -> { a = Author.find(17); c = a.flag_categories.create!(name: "f"); Categorization.unscoped.where(author_id: 17, category_id: c.id).pluck(:active) }
t["ids= through"] = -> { a = Author.find(18); a.category_ids = [1, 2, 3]; [Categorization.where(author_id: 18).pluck(:category_id).sort, Categorization.unscoped.where(author_id: 18).count] }
# has_many bookkeeping and in-memory changes.
t["build << delete replace"] = -> { a = Author.find(19); p1 = a.posts.build(title: "b1"); a.posts << Post.find(200); a.posts.delete(Post.find(200)); a.posts.replace(a.posts.to_a.first(2) + [Post.new(title: "r")]); a.save!; [a.posts.reload.map(&:title).sort, Post.where(id: 200).pluck(:author_id)] }
t["concat new then size"] = -> { a = Author.find(20); a.posts.concat(Post.new(title: "c1"), Post.new(title: "c2")); [a.posts.size, a.posts.target.count(&:new_record?), a.posts.count] }
t["through new records add remove"] = -> { p = Post.find(9); p.tags << Tag.new(name: "nt"); p.tags.delete(p.tags.first); [p.tags.size, p.tags.reload.size, p.taggings.reload.size] }
t["preload mixed loaded owners"] = -> { as = Author.where(id: [1, 2, 3]).order(:id).to_a; as[1].posts.to_a; ActiveRecord::Associations::Preloader.new(records: as, associations: :posts).call; as.map { |a| ids.(a.posts).sort } }
t["preload mixed loaded through"] = -> { as = Author.where(id: [1, 2, 3]).order(:id).to_a; as[0].post_tags.to_a; ActiveRecord::Associations::Preloader.new(records: as, associations: :post_tags).call; as.map { |a| ids.(a.post_tags).sort } }
t["preload mixed loaded has_one"] = -> { as = Author.where(id: [1, 2, 3]).order(:id).to_a; as[2].top_post; ActiveRecord::Associations::Preloader.new(records: as, associations: :top_post).call; as.map { |a| rec(a.top_post) } }
# New owners: in-memory through.
t["new owner with persisted post"] = -> { a = Author.new; a.posts << Post.find(8); [ids.(a.post_tags).sort, ids.(a.comments).sort] }
t["new owner built posts with tag ids"] = -> { a = Author.new; p = a.posts.build; p.taggings.build(tag_id: 3); p.taggings.build(tag_id: 4); ids.(a.post_tags).sort }
t["new owner read then build"] = -> { a = Author.new; p = a.posts.build; first = ids.(a.post_tags); p.taggings.build(tag: Tag.find(5)); [first, ids.(a.post_tags)] }
t["new owner save after read"] = -> { a = Author.new(name: "n"); p = a.posts.build(title: "np"); p.taggings.build(tag: Tag.find(2)); a.post_tags.to_a; a.save!; [Tagging.unscoped.where(taggable_id: p.id, taggable_type: "Post").count, a.post_tags.reload.size] }
t["new post commenters save"] = -> { po = Post.new(title: "x"); po.comments.build(body: "a", hidden: false); po.comments.to_a; po.save!; Comment.unscoped.where(post_id: po.id).count }
t["new owner has_one through"] = -> { a = Author.new; tp = Post.new(score: 1); tp.comments.build(score: 3); a.top_post = tp; rec(a.top_post_best_comment) }
t["new owner categories scoped"] = -> { a = Author.new; a.categorizations.build(category: Category.find(1), active: false); [ids.(a.categories), ids.(a.active_scoped_categories)] }
t["new owner preload"] = -> { a = Author.new; a.posts << Post.find(10); ActiveRecord::Associations::Preloader.new(records: [a], associations: :post_tags).call; ids.(a.post_tags).sort }
t["new owner strict"] = -> { a = Author.new; a.strict_loading!; p = a.posts.build; p.taggings.build(tag_id: 2); begin; ids.(a.post_tags); rescue => e; e.class.name; end }
# Stale targets.
t["stale belongs_to"] = -> { p = Post.find(11); p.author; p.author_id = 7; rec(p.author) }
t["stale belongs_to nil then id"] = -> { p = Post.new; p.author; p.author_id = 7; rec(p.author) }
t["stale polymorphic id no type"] = -> { tg = Tagging.new; tg.taggable; tg.taggable_id = 3; begin; rec(tg.taggable); rescue => e; e.class.name; end }
t["stale has_one through"] = -> { c = Comment.find(Comment.minimum(:id)); c.author; c.post_id = 12; rec(c.author) }
t["composite stale belongs_to"] = -> { o = Order.find([1, 1]); o.shop; o.shop_id = 2; rec(o.shop) }
t["composite partial nil"] = -> { o = Order.new(tenant_id: 1); rec(o.shop) }
t["composite preload partial nil"] = -> { os = [Order.new(tenant_id: 1, shop_id: nil), Order.find([2, 2])]; ActiveRecord::Associations::Preloader.new(records: os, associations: :shop).call; os.map { |o| rec(o.shop) } }
t["composite line_items via shop"] = -> { Shop.find([3, 2]).line_items.map { |l| rec(l) }.sort }
t["composite order find by ids"] = -> { Shop.find([1, 3]).orders.find([1, Order.where(tenant_id: 1, shop_id: 3).minimum(:id)]).then { |o| rec(o) } rescue $!.class.name }
# Dependent and rollback.
t["destroy rollback keeps loaded"] = -> { a = Author.find(21); a.posts.to_a; Author.transaction { a.destroy rescue nil; raise ActiveRecord::Rollback }; [a.posts.loaded?, a.posts.size, Post.where(author_id: 21).count] }

t.each { |n, fn| run_case("targeted #{n}") { v = nil; ActiveRecord::Base.transaction(requires_new: true) { v = fn.call.inspect; raise ActiveRecord::Rollback }; v } }
$out.close; $sql.close; $alloc.close
puts "#{TREE} #{ADAPTER} targeted: #{File.foreach("#{OUT}.tsv").count} cases"
