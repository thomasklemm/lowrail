# frozen_string_literal: true

# RAILS_TREE=dir ruby collection_ids.rb  collection_ids for each shape of association: ids, size and SQL, to diff between checkouts.
require "bundler/inline"
tree = ENV.fetch("RAILS_TREE")
gemfile { source "https://rubygems.org"; %w[activesupport activemodel activerecord].each { gem _1, path: "#{tree}/#{_1}" }; gem "sqlite3" }
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors) { _1.string :name }
  create_table(:posts) { |t| t.integer :author_id; t.string :title; t.integer :rank }
  create_table(:comments) { |t| t.integer :post_id; t.string :body }
  create_table(:taggings) { |t| t.integer :post_id; t.integer :tag_id }
  create_table(:tags) { _1.string :name }
end
class Tag < ActiveRecord::Base; end
class Comment < ActiveRecord::Base; end
class Tagging < ActiveRecord::Base; belongs_to :tag; belongs_to :post; end
class Post < ActiveRecord::Base
  has_many :comments; has_many :taggings; has_many :tags, through: :taggings
end
module Loud; def loud = map(&:id); end
class Author < ActiveRecord::Base
  has_many :posts
  { eager: -> { eager_load(:comments) }, eager_ref: -> { eager_load(:comments).where(comments: { body: "b" }) }, included: -> { includes(:comments) },
    included_ref: -> { includes(:comments).references(:comments) }, included_where: -> { includes(:comments).where(comments: { body: "b" }) },
    preloaded: -> { preload(:comments) }, both: -> { includes(:tags).eager_load(:comments) }, ordered: -> { order(rank: :desc) }, limited: -> { order(:rank).limit(2) },
    offset: -> { order(:rank).limit(2).offset(1) }, distinct: -> { distinct }, grouped: -> { group(:id) }, joined: -> { joins(:comments) },
    left: -> { left_joins(:comments) }, selected: -> { select(:title) }, extended: -> { extending(Loud) }, none: -> { none }, readonly: -> { readonly },
    from: -> { from("posts") }, unscoped: -> { unscope(:where) }, included_limit: -> { includes(:comments).order(:rank).limit(2) },
    reordered: -> { includes(:comments).order("comments.body").references(:comments) } }.each do |name, scope|
    has_many :"#{name}_posts", scope, class_name: "Post"
  end
  has_many :comments, through: :posts
  has_many :tags, through: :posts
  has_many :uniq_tags, -> { distinct }, through: :posts, source: :tags
  has_many :eager_comments, through: :eager_posts, source: :comments
  has_many :included_comments, through: :included_posts, source: :comments
  has_many :dj_taggings, through: :posts, source: :taggings, disable_joins: true
  has_many :title_posts, primary_key: :name, foreign_key: :title, class_name: "Post"
end
2.times do |n|
  a = Author.create!(name: "a#{n}")
  4.times { |i| p = a.posts.create!(title: "a#{i % 2}", rank: -i); i.times { p.comments.create!(body: %w[a b][_1 % 2]) }; p.tags << Tag.find_or_create_by!(name: "t#{i % 2}") }
end
Author.reflect_on_all_associations.each do |r|
  reader = "#{r.name.to_s.singularize}_ids"
  ways = {
    fresh: ->(a) { a.public_send(reader) }, twice: ->(a) { [a.public_send(reader), a.public_send(reader)] },
    loaded: ->(a) { a.public_send(r.name).load; a.public_send(reader) }, then_size: ->(a) { [a.public_send(reader), a.public_send(r.name).size] },
    new_owner: ->(_) { Author.new.public_send(reader) }, with_new: ->(a) { a.public_send(r.name).build; a.public_send(reader) },
    scoping: ->(a) { r.klass.where(id: 1..3).scoping { a.public_send(reader) } }, included_scoping: ->(a) { Post.includes(:comments).scoping { a.public_send(reader) } },
    cached: ->(a) { ActiveRecord::Base.cache { [a.public_send(reader), Author.find(a.id).public_send(reader)] } }, strict: ->(a) { a.strict_loading!; a.public_send(reader) },
    frozen: ->(a) { a.freeze; a.public_send(reader) },
  }
  ways.each do |way, call|
    sql = []
    a = Author.first
    sub = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, p| sql << [p[:name], p[:cached], p[:sql], p[:type_casted_binds]&.then { _1.respond_to?(:call) ? _1.call : _1 }] }
    out = begin call.(a).inspect rescue "#{$!.class}: #{$!.message.lines.first}".strip.gsub(/0x\h+/, "") end
    ActiveSupport::Notifications.unsubscribe(sub)
    puts [r.name, way, out, sql.inspect].join("\t")
  end
end
