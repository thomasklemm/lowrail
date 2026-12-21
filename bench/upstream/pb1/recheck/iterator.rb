require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:posts) { |t| t.integer :author_id; t.boolean :published }
end
class Post < ActiveRecord::Base; end
# Unsupported by design: this nonstandard iterator stops on a truthy block result.
class Conditions < ActiveSupport::HashWithIndifferentAccess
  def each
    super { |key, value| break if yield(key, value) }
  end
end
Post.create!(author_id: 17, published: true)
Post.create!(author_id: 18, published: true)
relation = Post.where(Conditions.new(published: true, author_id: 17))
puts relation.to_sql, relation.count
