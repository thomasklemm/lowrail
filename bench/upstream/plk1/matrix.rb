# pluck and ids on an unsaved owner, per kind of collection: the answer, and what the collection holds after the save
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.string :title }; create_table(:tags) { |t| t.string :name }
  create_table(:notes) { |t| t.integer :post_id; t.string :name }
  create_table(:taggings) { |t| t.integer :post_id, :tag_id }; create_table(:posts_tags, id: false) { |t| t.integer :post_id, :tag_id }
end
class Note < ActiveRecord::Base; end
class Tag < ActiveRecord::Base; end
class Tagging < ActiveRecord::Base; belongs_to :tag; end
class PostsTag < ActiveRecord::Base; end
class Post < ActiveRecord::Base
  has_many :notes; has_many :taggings; has_many :tags, through: :taggings
  has_and_belongs_to_many :labels, class_name: "Tag", join_table: :posts_tags, association_foreign_key: :tag_id
end
INSERT = { notes: ->(p) { Note.insert!({ post_id: p.id, name: "inserted" }) },
  tags: ->(p) { Tagging.insert!({ post_id: p.id, tag_id: Tag.create!(name: "inserted").id }) },
  labels: ->(p) { PostsTag.insert!({ post_id: p.id, tag_id: Tag.create!(name: "inserted").id }) } }
BEFORE = { "nothing" => ->(*) { }, "build" => ->(p, a) { p.public_send(a).build(name: "built") },
  "<< saved" => ->(p, a) { p.public_send(a) << p.association(a).klass.create!(name: "added") },
  "build on the join model" => ->(p, a) { a == :tags ? p.taggings.build(tag: Tag.create!(name: "joined")) : throw(:skip) } }
puts ActiveRecord.version
INSERT.each { |a, insert| BEFORE.each { |label, before| [[:pluck, :name], [:ids]].each { |read| catch(:skip) do
  post = Post.new(title: "t"); before.(post, a); got = post.public_send(a).public_send(*read)
  got = got.map { _1 ? "id" : nil } if read == [:ids]
  post.save!; insert.(post)
  puts "#{a}, #{label}, #{read[0]}: #{got}, after the save #{post.public_send(a).map(&:name).sort}, rows #{post.reload.public_send(a).size}"
end } } }
