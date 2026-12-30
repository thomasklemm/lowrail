# frozen_string_literal: true

# script/upstream-bench cases for table-names.patch: one tables_in_string call per size and shape of SQL.
# table_names_large.rb runs the same shapes at 1 MB.
require "active_record"
require "sqlite3"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.create_table(:posts) { |t| t.string :title }
class Post < ActiveRecord::Base
end
relation = Post.all

shapes = {
  "join" => 'INNER JOIN "comments" ON "comments"."post_id" = "posts"."id" AND comments.deleted_at IS NULL ',
  "no name" => "select count from everything where nothing matches here and more ",
  "only names" => "a.b c.d e.f ",
  "one letter words" => "a b c d e f ",
  "no letters" => "1 = 1, (2 + 3) * 45 <> 6789 ",
}
($table_names_sizes || [100, 2000]).each do |size|
  strings = shapes.transform_values { |s| (s * (size / s.size + 1))[0, size] }
  filler = strings["no name"]
  strings["name first"] = "posts.id #{filler}"[0, size]
  strings["name last"] = "#{filler[0, size - 9]} posts.id"
  strings.each do |shape, sql|
    sql = sql.dup.freeze
    UpstreamBench.report("#{shape}, #{size}") { relation.send(:tables_in_string, sql) }
  end
end
