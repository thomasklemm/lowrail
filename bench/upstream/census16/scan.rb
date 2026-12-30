require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.instance_eval do
  create_table(:authors) { |t| t.string :name; t.timestamps }
  create_table(:posts) { |t| t.string :title; t.integer :author_id; t.timestamps }
  create_table(:comments) { |t| t.string :body; t.integer :post_id; t.timestamps }
end
class Author < ActiveRecord::Base; has_many :posts; has_many :comments, through: :posts; end
class Post < ActiveRecord::Base; belongs_to :author; has_many :comments; end
class Comment < ActiveRecord::Base; belongs_to :post; end
a = Author.create!(name: "a"); q = a.posts.create!(title: "p"); q.comments.create!(body: "c"); q = Post.find(q.id)
out = { "joins through" => -> { Author.joins(:comments).to_sql }, "joins" => -> { Author.joins(:posts).to_sql }, "scope to_sql" => -> { a.association(:posts).reset_scope; a.posts.where(title: "x").to_sql },
  "save unchanged" => -> { q.save! }, "preload through" => -> { Author.preload(:comments).load }, "update" => -> { q.update!(title: "t#{rand(10**6)}") } }.map do |_, c|
  200.times { c.() }; GC.disable
  o = Array.new(3) { b = GC.stat(:total_allocated_objects); 20.times { c.() }; (GC.stat(:total_allocated_objects) - b) / 20.0 }.min
  t = Array.new(9) { x = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond); 100.times { c.() }; Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond) - x }.min / 100_000.0
  GC.enable; GC.start
  "%.1f/%.0f" % [o, t]
end
puts out.join("\t")
