require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_support/all"
require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.string :title }
  create_table(:articles) { |t| t.string :title }
  create_table(:people) { |t| t.string :name; t.boolean :active, default: true }
  create_table(:readers) { |t| t.integer :post_id, :person_id; t.boolean :active, default: true }
  create_table(:comments) { |t| t.integer :post_id }
  create_table(:tags) { |t| t.string :name }
  create_table(:taggings) { |t| t.integer :tag_id, :taggable_id; t.string :taggable_type }
  create_table(:rules)
  create_table(:categories)
  create_table(:cat_tags) { |t| t.integer :category_id; t.string :name }
  create_table(:rule_categories) { |t| t.integer :rule_id, :category_id }
end

class Person < ActiveRecord::Base
  default_scope { where(active: true) }
end
class Reader < ActiveRecord::Base
  default_scope { where(active: true) }
  belongs_to :post
  belongs_to :person
end
class Post < ActiveRecord::Base
  default_scope { where.not(title: nil) }
  has_many :readers
  has_many :people, through: :readers
end
class Article < ActiveRecord::Base
  default_scope { where.not(title: nil) }
end
class Comment < ActiveRecord::Base
  belongs_to :post, optional: true
  has_many :readers, through: :post
  has_many :people, through: :readers
end
class Tagging < ActiveRecord::Base
  belongs_to :tag
  belongs_to :taggable, polymorphic: true, optional: true
end
class Tag < ActiveRecord::Base
  has_many :taggings
  has_many :tagged_posts, through: :taggings, source: :taggable, source_type: "Post"
end
class CatTag < ActiveRecord::Base; end
class Category < ActiveRecord::Base
  has_many :cat_tags
end
class RuleCategory < ActiveRecord::Base
  belongs_to :category
  has_many :other_tags, through: :category, source: :cat_tags
end
class Rule < ActiveRecord::Base
  has_many :rule_categories
  has_many :nested, through: :rule_categories, source: :other_tags
end

def t(label)
  puts "#{label}: #{(yield.inspect rescue "#{$!.class}: #{$!.message.lines.first.chomp}")}"
end

puts ActiveRecord.version
ann = Person.create!(name: "Ann")
bob = Person.create!(name: "Bob")
post1 = Post.create!(title: "P1"); r1 = post1.readers.create!(person: ann)
post2 = Post.create!(title: "P2"); r2 = post2.readers.create!(person: bob)
art = Article.create!(title: "A1")
cat1 = Category.create!; cat1.cat_tags.create!(name: "a"); cat1.cat_tags.create!(name: "b")
cat2 = Category.create!; cat2.cat_tags.create!(name: "c")

t("1. read_records: default_scope belongs_to key changed (p.people, then r.person)") do
  p = Post.new
  r = p.readers.build(person_id: ann.id)
  before = p.people.map(&:name)
  r.person_id = bob.id
  [before, p.people.map(&:name), r.person&.name]
end

t("2. read_records: plain models (no default_scope), count -> to_a -> key=nil -> r.nested -> key=cat2 -> count/where") do
  rule = Rule.new
  j = rule.rule_categories.build(category_id: cat1.id)
  j.other_tags.count
  j.other_tags.to_a
  j.category_id = nil
  rule.nested.to_a
  j.category_id = cat2.id
  [j.other_tags.count, j.other_tags.where.not(name: nil).map(&:name)]
end

t("3. read_records: default_scope polymorphic type changed Article -> Post") do
  tag = Tag.new
  tg = tag.taggings.build(taggable_id: art.id, taggable_type: "Article")
  tag.tagged_posts.to_a
  tg.taggable_type = "Post"
  tg.taggable_id = post1.id
  tag.tagged_posts.map(&:title)
end

t("4. find_target_in_memory: default_scope nested hmt c.readers -> post_id=nil -> c.people -> post_id=post2 -> c.readers") do
  c = Comment.new(post_id: post1.id)
  before = c.readers.map(&:id)
  c.post_id = nil
  mid = c.people.map(&:name)
  c.post_id = post2.id
  after = c.readers.map(&:id)
  [before == [r1.id], mid, after == [r2.id], after]
end
