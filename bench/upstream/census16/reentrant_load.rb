# EJD1: loading a relation again from a query subscriber, while its own eager loading query runs.
# The nested load runs its ID query, then raises (nested: fails) or finishes (nested: loads).
require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.instance_eval { create_table(:posts); create_table(:comments) { |t| t.integer :post_id } }
class Comment < ActiveRecord::Base; end
class Post < ActiveRecord::Base; has_many :comments; end
post = Post.create!; 2.times { Comment.create!(post_id: post.id) }
{ fails: Post.eager_load(:comments).order(:id).limit(1), loads: Post.eager_load(:comments).order(:id) }.each do |how, r|
  state = 0
  handler = lambda do |*args|
    sql = args.last[:sql]
    next unless sql.start_with?("SELECT")
    if state == 1 && how == :fails
      state = 2; raise "nested"
    elsif state == 0 && sql.include?("t0_r0")
      state = 1
      begin; r.load; rescue RuntimeError => e; raise unless e.message == "nested"; end
    end
  end
  result = begin
    ActiveSupport::Notifications.subscribed(handler, "sql.active_record") { r.load }
    r.map { |p| [p.id, p.association(:comments).loaded?] }.inspect
  rescue => e then "#{e.class}: #{e.message.lines.first.strip[0, 90]}"
  end
  puts "nested #{how}: #{result}"
end
