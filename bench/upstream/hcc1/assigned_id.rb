require 'active_record'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.integer :taggings_count, default: 0 }
  create_table(:tags) { |t| t.integer :taggings_count, default: 0 }
  create_table(:taggings) { |t| t.references :post; t.references :tag }
end
class Post < ActiveRecord::Base
  has_many :taggings
  has_many :tags, through: :taggings
end
class Tagging < ActiveRecord::Base
  belongs_to :post, counter_cache: true
  belongs_to :tag, counter_cache: true
end
class Tag < ActiveRecord::Base; end
[:through, :plain, :clear, :clear_tx].each do |op|
  post = Post.create!
  tag = Tag.create!
  tagging = post.taggings.create!(tag: tag)
  other = Post.new(id: post.id)
  result = begin
    case op
    when :through then other.tags.delete(tag)
    when :plain then other.taggings.delete(tagging)
    when :clear then other.tags.clear
    when :clear_tx then Post.transaction { other.tags.clear }
    end
    'ok'
  rescue => e
    e.message
  end
  puts "#{op}: #{result}; post=#{post.reload.taggings_count}/#{post.taggings.count} tag=#{tag.reload.taggings_count}/#{Tagging.where(tag: tag).count}"
end
