# frozen_string_literal: true

require "active_record"
require "active_support/hash_with_indifferent_access"

class ReverseConditions < ActiveSupport::HashWithIndifferentAccess
  def flat_map(&block)
    super.reverse
  end
end

class Post < ActiveRecord::Base
end

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
Post.connection.create_table(:posts) do |t|
  t.boolean :published
  t.integer :author_id
end

conditions = { published: true, author_id: 1 }
puts Post.where(conditions).to_sql
puts Post.where(ReverseConditions.new(conditions)).to_sql
