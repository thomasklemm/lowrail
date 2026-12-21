# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:posts) do |t|
    t.boolean :published
    t.integer :author_id
    t.string :title
    t.integer :score
  end
end

class Post < ActiveRecord::Base
end

builder = Post.predicate_builder
one = { "published" => true }.freeze
two = { "published" => true, "author_id" => 17 }.freeze
many = two.merge("title" => "Hello", "score" => 4, "id" => 12).freeze

UpstreamBench.report("one") { builder.expand_from_hash(one) }
UpstreamBench.report("two") { builder.expand_from_hash(two) }
UpstreamBench.report("five") { builder.expand_from_hash(many) }
UpstreamBench.report("where") { Post.where(published: true) }
