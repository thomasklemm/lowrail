# has_many :through on an unsaved owner after a key was cleared, or through a new record that already has an id
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.string :title }; create_table(:tags) { |t| t.string :name }; create_table(:people) { |t| t.string :name }
  create_table(:taggings) { |t| t.integer :tag_id, :taggable_id; t.string :taggable_type }
  create_table(:readers) { |t| t.integer :post_id, :person_id }; create_table(:comments) { |t| t.integer :post_id }
  create_table(:authors); create_table(:articles, id: :string) { |t| t.integer :author_id }; create_table(:notes) { |t| t.string :article_id }
end
class Post < ActiveRecord::Base; has_many :readers; has_many :people, through: :readers; end
class Person < ActiveRecord::Base; end
class Reader < ActiveRecord::Base; belongs_to :person; end
class Comment < ActiveRecord::Base; belongs_to :post, optional: true; has_many :people, through: :post; end
class Tagging < ActiveRecord::Base; belongs_to :taggable, polymorphic: true, optional: true; end
class Tag < ActiveRecord::Base; has_many :taggings; has_many :tagged_posts, through: :taggings, source: :taggable, source_type: "Post"; end
class Author < ActiveRecord::Base; has_many :articles; has_many :notes, through: :articles; end
class Article < ActiveRecord::Base; has_many :notes; end
class Note < ActiveRecord::Base; end
def t(label) = puts("#{label}: #{(yield.inspect rescue $!.class)}")
puts ActiveRecord.version
post = Post.create!(title: "p"); post.readers.create!(person: Person.create!(name: "Ann"))
t("polymorphic source, type cleared: empty?") { tag = Tag.new; tag.taggings.build(taggable: post).taggable_type = nil; tag.tagged_posts.empty? }
t("belongs_to on the way, key cleared: post, people") { c = Comment.new(post: post); c.post_id = nil; people = c.people.map(&:name); [c.post, people] }
t("through record with a preset id: empty?, notes seen after the save") { a = Author.new; b = a.articles.build(id: "x1"); e = a.notes.empty?; a.save!; Note.insert!({ article_id: "x1" }); [e, b.notes.size] }
t("the same with strict loading: empty?") { a = Author.new; a.articles.build(id: "x2").strict_loading!; a.notes.empty? }
