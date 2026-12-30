require 'active_record'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.integer :comments_count, default: 0, null: false }
  create_table(:comments) { |t| t.references :commentable, polymorphic: true }
  create_table(:articles) { |t| t.integer :notes_count, default: 0, null: false }
  create_table(:notes) { |t| t.references :article }
end
ActiveRecord::Base.automatic_scope_inversing = true
class Post < ActiveRecord::Base
  has_many :comments, as: :commentable, inverse_of: false
end
class Comment < ActiveRecord::Base
  belongs_to :commentable, polymorphic: true, counter_cache: true, optional: true
end
class Article < ActiveRecord::Base
  has_many :notes, foreign_key: :article_id
end
class Note < ActiveRecord::Base
  belongs_to :article, counter_cache: true, optional: true
end
[[Post, Comment, :comments], [Article, Note, :notes]].each do |klass, child, assoc|
  puts "#{klass} tracked=#{klass._counter_cache_columns.inspect} inverse=#{klass.reflect_on_association(assoc).inverse_of&.name.inspect}"
  [false, true].product([:clear, :clear_unsaved, :swap, :assign_empty_unsaved, :just_assign, :just_empty]).each do |partial, op|
    ActiveRecord::Base.partial_inserts = partial
    p = klass.new
    counter = "#{assoc}_count"
    collection = p.public_send(assoc)
    begin
      case op
      when :clear then collection << child.create!; collection.clear
      when :clear_unsaved then collection << child.new; collection.clear
      when :swap then collection << child.create!; collection.replace([child.new])
      when :assign_empty_unsaved then collection.replace([child.new]); collection.replace([])
      when :just_assign then collection.replace([child.new])
      when :just_empty then collection.replace([])
      end
      pre = p[counter]
      p.save!
      out = "pre=#{pre} mem=#{p[counter]} db=#{p.reload[counter]} rows=#{p.public_send(assoc).count}"
    rescue => e
      out = "#{e.class}: #{e.message}"
    end
    puts "partial=#{partial} #{op} #{out}"
  end
end
