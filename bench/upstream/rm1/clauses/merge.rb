# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:posts) { |t| t.boolean :published; t.integer :author_id }
end
class Post < ActiveRecord::Base; end

left = Post.where(published: true)
right = Post.where(author_id: 1)
all = Post.all
limited = Post.limit(2)
grouped = left.group(:author_id).having("COUNT(*) > 1")
filtered = right.having("COUNT(*) < 5")

cases = {
  "where.merge(where)" => -> { left.merge(right) },
  "where.merge(all)" => -> { left.merge(all) },
  "all.merge(limit)" => -> { all.merge(limited) },
  "both populated" => -> { grouped.merge(filtered) },
  "only right populated" => -> { all.merge(filtered) }
}
cases.each_with_index do |(name, call), i|
  UpstreamBench.report(name, &call) if !ENV["CASE"] || ENV["CASE"] == i.to_s
end
