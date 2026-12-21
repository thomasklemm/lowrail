# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  self.verbose = false
  create_table :posts do |t|
    t.boolean :published
    t.integer :author_id
  end
end

class Post < ActiveRecord::Base
end

Post.create!(published: true, author_id: 1)
Post.create!(published: false, author_id: 2)
raise if Post.connection.query_cache_enabled
raise unless Post.where(published: true).load.map(&:author_id) == [1]

builder = Post.predicate_builder
one = { "published" => true }.freeze
two = { "published" => true, "author_id" => 1 }.freeze

UpstreamBench.report("one") { builder.expand_from_hash(one) }
UpstreamBench.report("two") { builder.expand_from_hash(two) }
UpstreamBench.report("sql") { Post.where(published: true).to_sql }
UpstreamBench.report("load") { Post.where(published: true).load }
