# eager_load of a has_one whose scope has only an offset, with limits_per_record: the join returns several rows per
# owner, so the owners' own LIMIT/OFFSET counts rows and the record read per owner is any of them.
#   ruby has_one_offset_lpr.rb [sqlite|pg]   prints OLD (matches lazy loading), NEW (differs) or SKIP
require "active_record"

if ARGV[0] == "pg"
  ActiveRecord::Base.establish_connection(adapter: "postgresql", database: ENV.fetch("PGDATABASE", "lowrail_assoc_repro"))
else
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true)
  create_table(:posts, force: true) { |t| t.integer :author_id }
end

class Post < ActiveRecord::Base; end
class Author < ActiveRecord::Base
  has_one :second_post, -> { order(:id).offset(1) }, class_name: "Post"
end
puts "SKIP: no limits_per_record_by_default" or exit unless Author.respond_to?(:limits_per_record_by_default=)
Author.limits_per_record_by_default = true

5.times do |i|
  author = Author.create!(id: i + 1)
  3.times { |j| Post.create!(id: 10 * (i + 1) + j, author_id: author.id) }
end

lazy = Author.order(:id).limit(2).offset(1).map { |a| [a.id, a.second_post&.id] }
eager = Author.order(:id).limit(2).offset(1).eager_load(:second_post).map { |a| [a.id, a.second_post&.id] }
puts "lazy  #{lazy.inspect}"
puts "eager #{eager.inspect}"
puts(lazy == eager ? "OLD" : "NEW")
