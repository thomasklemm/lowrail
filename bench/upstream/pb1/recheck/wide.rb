# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
columns = Array.new(20) { |i| "column_#{i}" }
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:posts) do |t|
    columns.each { |name| t.integer name }
  end
end

class Post < ActiveRecord::Base
end

builder = Post.predicate_builder
conditions = columns.each_with_index.to_h.freeze
UpstreamBench.report("twenty") { builder.expand_from_hash(conditions) }
