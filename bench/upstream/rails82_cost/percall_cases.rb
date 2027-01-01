# frozen_string_literal: true

module Percall
  CASES = {}
  def self.on(name, &call) = CASES[name] = call

  author = Author.find(2)
  post = Post.find(5)
  comment = CountedComment.find(7)
  ticket = Ticket.first
  n = 0
  string_join = "INNER JOIN authors writers ON writers.id = posts.author_id"

  # Loads
  on("find") { Author.find(2) }
  on("find_by") { Author.find_by(email: "a3@example.com") }
  on("where load 20") { Author.where(admin: false).limit(20).load }
  on("where 60 attributes") { Post.where(published: true).map { |p| [p.id, p.title, p.score] } }
  on("where to_sql") { Post.where(author_id: 1, published: true).order(:id).limit(5).to_sql }
  on("where in 20") { Post.where(id: (1..20).to_a).load }
  on("where hash join") { Post.joins(:author).where(authors: { admin: false }).limit(10).load }
  on("where or") { Post.where(score: 1).or(Post.where(score: 2)).load }
  on("where not") { Post.where.not(score: [1, 2]).limit(5).load }
  on("where string bind") { Post.where("score > ?", 5).limit(5).load }
  on("where associated") { Post.where.associated(:author).limit(5).load }
  on("where missing") { Author.where.missing(:posts).load }
  on("scope chain") { Post.published.popular.order(score: :desc, id: :asc).limit(5).load }
  on("merge scope") { Author.joins(:posts).merge(Post.published.popular).distinct.load }
  on("select columns") { Post.select(:id, :title).limit(20).map(&:title) }
  on("first") { Post.order(:score).first }
  on("last") { Post.last }
  on("take") { Post.take }
  on("exists?") { Post.exists?(author_id: 2) }
  on("relation any?") { Post.where(author_id: 2).any? }
  on("relation many?") { Post.where(author_id: 2).many? }
  on("relation one?") { Post.where(author_id: 2).one? }
  on("relation none?") { Post.where(author_id: 2).none? }
  on("find_each 60") { c = 0; Post.find_each(batch_size: 20) { c += 1 }; c }
  on("in_batches ids") { Post.in_batches(of: 20).map { |r| r.ids.size } }
  on("find_or_create_by") { Author.find_or_create_by(email: "a3@example.com") }
  on("async load") { Post.where(author_id: 2).load_async.to_a }

  # Calculations
  on("count") { Post.where(published: true).count }
  on("count column") { Post.count(:author_id) }
  on("count distinct") { Post.distinct.count(:author_id) }
  on("group count") { Post.group(:author_id).count }
  on("sum") { Post.sum(:score) }
  on("maximum") { Post.maximum(:score) }
  on("average") { Post.average(:score) }
  on("pluck") { Post.limit(20).pluck(:title) }
  on("pluck 3") { Post.limit(20).pluck(:id, :title, :created_at) }
  on("pluck join") { Post.joins(:author).limit(20).pluck("authors.name", :title) }
  on("pick") { Post.where(id: 3).pick(:title) }
  on("ids") { Post.where(published: true).ids }
  on("ids order") { Post.order(:score, :id).limit(10).ids }
  on("ids loaded") { r = Post.where(author_id: 2).load; r.ids }

  # Eager loading
  on("includes belongs_to") { Post.includes(:author).limit(20).load }
  on("includes where string references") { Post.includes(:author).where("authors.admin = ?", false).references(:authors).load }
  on("includes where hash") { Post.includes(:author).where(authors: { admin: false }).load }
  on("includes string join") { Post.includes(:author).joins(string_join).order("writers.name").limit(20).load }
  on("preload belongs_to") { Post.preload(:author).limit(20).load }
  on("preload has_many") { Author.preload(:posts).load }
  on("preload has_many scope") { Author.preload(:published_posts).load }
  on("preload has_one") { Author.preload(:profile).load }
  on("preload has_one ordered") { Author.preload(:latest_post).load }
  on("preload through") { Author.preload(:comments).load }
  on("preload through ordered") { Author.preload(:ordered_comments).load }
  on("preload through distinct") { Author.preload(:tags).load }
  on("preload has_one through") { Post.preload(:profile).load }
  on("preload polymorphic") { Tagging.preload(:taggable).load }
  on("preload polymorphic through") { Post.preload(:tags).load }
  on("preload source_type") { Tag.preload(:posts).load }
  on("preload nested") { Author.preload(posts: [:comments, :tags]).load }
  on("preload 1 record") { Author.where(id: 2).preload(:posts, :profile).load }
  on("eager_load belongs_to") { Post.eager_load(:author).limit(20).load }
  on("eager_load has_many") { Author.eager_load(:posts).load }
  on("eager_load has_many limit") { Author.eager_load(:posts).order(:id).limit(5).load }
  on("eager_load limit joined order") { Author.eager_load(:posts).order("posts.score desc, authors.id").limit(5).load }
  on("eager_load through") { Author.eager_load(:comments).load }
  on("eager_load nested") { Author.eager_load(posts: :comments).load }
  on("eager_load count") { Author.eager_load(:posts).count }
  on("eager_load count limit") { Author.eager_load(:posts).limit(5).count }
  on("eager_load ids") { Author.eager_load(:posts).ids }
  on("eager_load ids order") { Author.eager_load(:posts).order("authors.name").ids }
  on("eager_load ids limit") { Author.eager_load(:posts).order(:id).limit(5).ids }
  on("eager_load pluck") { Author.eager_load(:posts).pluck(:name) }
  on("eager_load pluck joined") { Author.eager_load(:posts).pluck(:name, "posts.title") }
  on("eager_load distinct pluck") { Author.eager_load(:posts).distinct.pluck(:name).sort }
  on("eager_load pick") { Author.eager_load(:posts).order(:id).pick(:name) }
  on("eager_load exists?") { Author.eager_load(:posts).where(posts: { score: 3 }).exists? }
  on("eager_load sum") { Author.eager_load(:posts).sum(:posts_count) }
  on("eager_load maximum") { Author.eager_load(:posts).maximum(:id) }
  on("eager_load find") { Author.eager_load(:posts).find(2) }
  on("eager_load first") { Author.eager_load(:posts).first }
  on("eager_load where first") { Author.eager_load(:posts).where(posts: { score: 3 }).first }
  on("eager_load any?") { Author.eager_load(:posts).any? }
  on("eager_load in subquery") { Comment.where(author_id: Author.eager_load(:posts).where(posts: { score: 3 })).load }
  on("includes count") { Author.includes(:posts).count }
  on("includes ids") { Author.includes(:posts).ids }
  on("includes pluck") { Author.includes(:posts).pluck(:name) }
  on("includes exists?") { Author.includes(:posts).exists? }
  on("includes cache_key_with_version") { Author.includes(:posts).cache_key_with_version }
  on("cache_key_with_version") { Author.where(admin: false).cache_key_with_version }
  on("eager_load cache_version") { Author.eager_load(:posts).cache_version }
  on("left_joins count") { Author.left_joins(:posts).distinct.count }
  on("joins") { Author.joins(:posts).load }
  on("joins through") { Author.joins(:comments).limit(10).load }
  on("joins nested to_sql") { Author.joins(posts: :comments).to_sql }
  on("in subquery relation") { Comment.where(post_id: Post.published).limit(5).load }

  # Associations
  on("belongs_to reader load") { post.association(:author).reset; post.author }
  on("has_many reader load") { author.association(:posts).reset; author.posts.to_a }
  on("has_many scoped load") { author.association(:published_posts).reset; author.published_posts.to_a }
  on("has_many through load") { author.association(:comments).reset; author.comments.to_a }
  on("has_many through distinct load") { author.association(:tags).reset; author.tags.to_a.sort_by(&:id) }
  on("has_one load") { author.association(:profile).reset; author.profile }
  on("has_one ordered load") { author.association(:latest_post).reset; author.latest_post }
  on("has_one through load") { post.association(:profile).reset; post.profile }
  on("has_many where") { author.posts.where(published: true).to_a }
  on("has_many scope call") { author.posts.published.to_a }
  on("has_many count") { author.posts.count }
  on("has_many size") { author.association(:posts).reset; author.posts.size }
  on("has_many exists?") { author.posts.exists? }
  on("has_many any?") { author.association(:posts).reset; author.posts.any? }
  on("has_many empty?") { author.association(:posts).reset; author.posts.empty? }
  on("has_many many?") { author.association(:posts).reset; author.posts.many? }
  on("has_many first") { author.association(:posts).reset; author.posts.first }
  on("has_many find") { author.association(:posts).reset; author.posts.find(4) }
  on("has_many ids") { author.association(:posts).reset; author.posts.ids }
  on("has_many post_ids") { author.association(:posts).reset; author.post_ids }
  on("has_many pluck") { author.association(:posts).reset; author.posts.pluck(:title) }
  on("has_many include?") { author.association(:posts).reset; author.posts.include?(post) }
  on("has_many through count") { author.comments.count }
  on("has_many through ids") { author.association(:comments).reset; author.comment_ids }
  on("has_many through pluck") { author.comments.pluck(:body) }
  on("has_many through first") { author.association(:comments).reset; author.comments.first }
  on("has_many through exists?") { author.comments.exists? }
  on("has_many through where") { author.comments.where(stars: 2).to_a }
  on("has_many loaded each") { author.posts.load; author.posts.map(&:id) }
  on("has_many build") { author.association(:posts).reset; author.posts.build(title: "x").title }
  on("disable_joins load") { author.association(:dj_comments).reset; author.dj_comments.to_a }
  on("disable_joins count") { author.association(:dj_comments).reset; author.dj_comments.count }
  on("disable_joins ids") { author.association(:dj_comments).reset; author.dj_comments.ids }
  on("disable_joins pluck") { author.association(:dj_comments).reset; author.dj_comments.pluck(:body) }
  on("disable_joins first") { author.association(:dj_comments).reset; author.dj_comments.first }
  on("disable_joins limit") { author.association(:dj_comments).reset; author.dj_comments.limit(3).to_a }
  on("disable_joins exists?") { author.association(:dj_comments).reset; author.dj_comments.exists? }
  on("disable_joins where") { author.association(:dj_comments).reset; author.dj_comments.where(stars: 2).to_a }
  on("disable_joins find") { author.association(:dj_comments).reset; author.dj_comments.find(author.comments.first.id) }

  # Writes
  on("create destroy") { Author.create!(name: "x", email: "y").destroy!; nil }
  on("create destroy dependent") { p = Post.create!(title: "x", author_id: 1); p.destroy!; nil }
  on("create counter cache touch") { CountedComment.create!(body: "x", post_id: 9).destroy!; nil }
  on("update") { post.update!(title: "t#{(n += 1) % 2}"); nil }
  on("update unchanged") { post.save! }
  on("update touch parent") { comment.update!(body: "b#{(n += 1) % 2}"); nil }
  on("update lock_version") { ticket.update!(title: "t#{(n += 1) % 2}"); nil }
  on("update store accessor") { ticket.update!(color: "c#{(n += 1) % 2}"); nil }
  on("update_columns") { post.update_columns(score: (n += 1) % 2); nil }
  on("touch") { post.touch }
  on("increment!") { post.increment!(:score); nil }
  on("toggle enum") { (n += 1).even? ? post.live! : post.draft!; nil }
  on("invalid save") { Post.new(title: "", author_id: 1).save }
  on("valid?") { post.valid? }
  on("insert_all delete") { Tag.insert_all([{ name: "zz" }, { name: "zy" }]); Tag.where(name: %w[zz zy]).delete_all }
  on("upsert_all") { Tag.upsert_all([{ id: 1, name: "tag0" }, { id: 2, name: "tag1" }]); nil }
  on("update_all") { Post.where(author_id: 3).update_all(score: 1) }
  on("update_all eager_load") { Post.eager_load(:author).where(authors: { id: 3 }).update_all(score: 1) }
  on("delete_all none") { Post.where(author_id: -1).delete_all }
  on("delete_all joins none") { Post.joins(:author).where(authors: { id: -1 }).delete_all }
  on("touch_all") { Post.where(author_id: 3).touch_all }
  on("transaction") { Post.transaction { 1 } }
  on("nested transaction") { Post.transaction { Post.transaction(requires_new: true) { Post.where(id: 1).update_all(score: 1) } } }
  on("with_lock") { post.with_lock { 1 } }
  on("reload") { post.reload }
  on("habtm-like push delete") { t = Tag.find(6); p = Post.find(1); p.tags << t; p.tags.delete(t); p.tags.size }
  on("assign ids") { Post.find(1).tag_ids = [1, 2] }

  # Records
  on("new") { Post.new(title: "a", author_id: 1).title }
  on("dup") { post.dup.title }
  on("as_json") { post.as_json }
  on("to_json 20") { Author.limit(20).to_json.size }
  on("attributes") { post.attributes.size }
  on("read_attribute") { post[:title] }
  on("generated reader") { post.title }
  on("id") { post.id }
  on("enum predicate") { post.live? }
  on("changed?") { post.changed? }
  on("cache_key_with_version record") { post.cache_key_with_version.size }
  on("marshal") { Marshal.load(Marshal.dump(post)).id }
  on("signed_id") { post.signed_id.nil? }
  on("lease_connection") { Author.lease_connection.nil? }
  on("with_connection") { Author.with_connection { _1.nil? } }
  on("select_all") { Author.lease_connection.select_all("SELECT 1 AS a").to_a }
  on("find_by_sql") { Author.find_by_sql(["SELECT * FROM authors WHERE id = ?", 1]) }
  on("query cache hit") { Author.cache { Author.find(1); Author.find(1) } }
  on("query cache where hit") { Author.cache { Author.where(id: 1).to_a; Author.where(id: 1).to_a } }

  # Requests without a router-heavy app
  session = ActionDispatch::Integration::Session.new(Rails.application)
  session.host!("localhost")
  status = ->(path, **kw) { session.get(path, **kw); [session.response.status, session.response.body.gsub(/content="[^"]{40,}"|value="[^"]{40,}"/, "")] }
  on("GET index html") { status.("/posts") }
  on("GET edit html") { status.("/posts/5/edit") }
  on("GET show json") { status.("/posts/5") }
  on("GET api json") { status.("/api") }
  on("GET api none") { status.("/none") }
  on("GET 404") { session.get("/missing"); session.response.status }
  on("PATCH redirect") do
    ActionController::Base.allow_forgery_protection = false
    session.patch("/posts/5", params: { post: { title: "t#{(n += 1) % 2}", published: "1" } })
    [session.response.status, session.response.location]
  ensure
    ActionController::Base.allow_forgery_protection = true
  end

  # Views and helpers
  urls = Rails.application.routes.url_helpers
  view = ApplicationController.helpers
  view.singleton_class.include(urls)
  controller = PostsController.new
  controller.request = ActionDispatch::TestRequest.create
  view = controller.view_context
  posts = Post.includes(:author).limit(20).to_a
  on("post_path") { urls.post_path(post) }
  on("post_path id") { urls.post_path(5) }
  on("posts_path query") { urls.posts_path(page: 2, q: "a") }
  on("post_url") { urls.post_url(post) }
  on("polymorphic_path") { urls.polymorphic_path([post, :comments]) }
  on("url_for hash") { urls.url_for(controller: "posts", action: "show", id: 5, only_path: true) }
  on("link_to") { view.link_to("a", "/b", class: "c", data: { turbo: false }) }
  on("link_to record") { view.link_to("a", post) }
  on("tag.div") { view.tag.div("a", class: ["b", { c: true }], data: { id: 1 }) }
  on("content_tag") { view.content_tag(:p, "a", class: "b") }
  on("button_to") { view.button_to("Go", "/x", method: :delete).size }
  on("button_to params") { view.button_to("Go", "/x", params: { a: 1, b: { c: 2 } }).size }
  on("form_with") { view.form_with(model: post) { |f| f.text_field(:title) + f.submit }.size }
  on("form_with fields") { view.form_with(model: post) { |f| f.label(:title) + f.text_field(:title) + f.text_area(:body) + f.check_box(:published) + f.hidden_field(:score) }.size }
  on("select helper") { view.select_tag(:a, view.options_for_select([["a", 1], ["b", 2], ["c", 3]], 2)) }
  on("image_tag") { view.image_tag("/a.png", alt: "x") }
  on("time_tag") { view.time_tag(post.created_at) }
  on("number_to_currency") { view.number_to_currency(1234.5) }
  on("number_with_delimiter") { view.number_with_delimiter(1234567) }
  on("truncate") { view.truncate("word " * 20, length: 30) }
  # Component objects as production renders them, with deprecations off. phlex-rails 2.4's render_in takes one argument.
  ActionView.deprecator.silenced = true
  plain, takes_locals = Object.new, Object.new
  def plain.render_in(view_context, &block) = "a"
  def takes_locals.render_in(view_context, locals: nil, **, &block) = "a"
  deep = ->(n, &b) { n.zero? ? b.call : deep.call(n - 1, &b) }
  on("render component") { view.render(takes_locals) }
  on("render component one argument") { view.render(plain) }
  on("render component one argument, 100 frames deeper") { deep.call(50) { view.render(plain) } }
  on("sanitize") { view.sanitize("<p>a <b>b</b></p><script>x</script>") }
  on("simple_format") { view.simple_format("a\n\nb\nc") }
  on("pluralize") { view.pluralize(2, "post") }
  on("l time") { I18n.l(post.created_at, format: :short) }
  on("t") { I18n.t("date.formats.default") }
  on("distance_of_time") { view.distance_of_time_in_words(0, 4000) }
  on("dom_id") { view.dom_id(post) }
  on("render collection") { view.render(partial: "posts/post", collection: posts, as: :post).size }
  on("render partial") { view.render("posts/post", post: posts.first).size }

  # Jobs and mail
  on("job enqueue") { PostJob.perform_later(post, a: 1); ActiveJob::Base.queue_adapter.enqueued_jobs.clear; nil }
  payload = PostJob.new(post, { "a" => 1 }).serialize
  on("job execute") { ActiveJob::Base.execute(payload.deep_dup) }
  on("mail deliver_now") { PostMailer.created(post).deliver_now; ActionMailer::Base.deliveries.clear; nil }
  on("mail deliver_later") { PostMailer.created(post).deliver_later; ActiveJob::Base.queue_adapter.enqueued_jobs.clear; nil }

  # Active Support and parameters
  cache = ActiveSupport::Cache::MemoryStore.new
  cache.write("k", "v")
  on("cache read") { cache.read("k") }
  on("cache fetch hit") { cache.fetch("k") { 1 } }
  on("cache fetch record hit") { cache.fetch([post, "a"]) { "x" } }
  on("cache write") { cache.write("w", "v") }
  on("cache fetch_multi") { cache.fetch_multi("k", "k2") { |k| k } }
  on("notifications instrument") { ActiveSupport::Notifications.instrument("x.y", a: 1) { 1 } }
  on("params permit") { ActionController::Parameters.new(post: { title: "a", body: "b", x: 1 }).require(:post).permit(:title, :body).to_h }
  on("params expect") { ActionController::Parameters.new(post: { title: "a", tags: ["b"] }).expect(post: [:title, tags: []]).to_h }
  on("to_query") { { a: 1, b: [1, 2], c: { d: 3 } }.to_query }
  on("to_json hash") { { a: 1, b: [1, "x<y"], c: nil, d: post.created_at }.to_json }
  on("deep_symbolize_keys") { { "a" => { "b" => [{ "c" => 1 }] } }.deep_symbolize_keys }
  on("with_indifferent_access") { { a: { b: 1 } }.with_indifferent_access[:a]["b"] }
  on("time in zone advance") { (post.created_at + 1.day).beginning_of_week.to_s }
  on("duration arithmetic") { (1.month + 2.days).inspect }
  on("Time.zone.parse") { Time.zone.parse("2026-12-01 12:00:00").to_i }
  on("underscore camelize") { ["AdminUser".underscore, "admin_user".camelize, "post".pluralize] }
  on("parameterize") { "Hello World ä".parameterize }
  on("number presence blank") { ["", nil, "a"].map(&:presence) }
  on("message verifier") { v = ActiveSupport::MessageVerifier.new("s" * 32); v.verify(v.generate("a")) }
  on("Current attributes") { Percall::Current.set(user: 1) { Percall::Current.user } }
  class Current < ActiveSupport::CurrentAttributes
    attribute :user
  end
end
