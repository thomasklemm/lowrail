# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.logger = nil
ActiveRecord::Migration.verbose = false
groups = $dt1_groups || 9
ActiveRecord::Schema.define do
  create_table :posts do |t|
    groups.times { |i| t.string "title_#{i}"; t.integer "count_#{i}"; t.boolean "flag_#{i}" }
    t.timestamps
  end
end

class Post < ActiveRecord::Base; end

values = {}
groups.times { |i| values.merge!("title_#{i}" => "Hello", "count_#{i}" => i, "flag_#{i}" => true) }
id = Post.create!(values).id
all_names = Post.column_names.reject { |c| c == "id" }
all_readers = all_names.map(&:to_sym)

UpstreamBench.report("find, then changed? (30 cols)") do
  Post.find(id).changed?
end

UpstreamBench.report("find, then update! of one column (30 cols)") do
  post = Post.find(id)
  post.update!(count_0: post.count_0 + 1)
end

UpstreamBench.report("materialized, then update! (CASA)") do
  post = Post.find(id)
  post.attributes_before_type_cast
  post.update!(count_0: post.count_0 + 1)
end

UpstreamBench.report("all-built unmaterialized, then update! (CASA)") do
  post = Post.find(id)
  attrs = post.instance_variable_get(:@attributes)
  all_names.each { |n| attrs[n] }
  post.update!(count_0: post.count_0 + 1)
end

UpstreamBench.report("all-read, then update! (CASA)") do
  post = Post.find(id)
  all_readers.each { |m| post.public_send(m) }
  post.update!(count_0: post.count_0 + 1)
end

UpstreamBench.report("reused record, two update! calls") do
  post = Post.find(id)
  post.update!(count_0: post.count_0 + 1)
  post.update!(count_0: post.count_0 + 1)
end
