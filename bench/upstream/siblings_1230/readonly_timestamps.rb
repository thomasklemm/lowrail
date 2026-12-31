# Everything that touches a row whose timestamp is attr_readonly: what it returns or raises, and what the row and the record say after.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord.raise_on_assign_to_attr_readonly = ENV["RAISE"] != "0" if ActiveRecord.respond_to?(:raise_on_assign_to_attr_readonly=)
ActiveRecord::Base.record_timestamps = true
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.integer :views, default: 0; t.integer :comments_count, default: 0; t.datetime :updated_at; t.datetime :seen_at; t.integer :lock_version, default: 0 }
  create_table(:comments) { |t| t.integer :post_id; t.string :body }
end
OLD = Time.utc(2020)
{ "nothing" => [], "updated_at" => [:updated_at], "seen_at" => [:seen_at], "views" => [:views], "comments_count" => [:comments_count] }.each do |label, readonly|
  Object.send(:remove_const, :Post) if defined?(Post); Object.send(:remove_const, :Comment) if defined?(Comment)
  class Post < ActiveRecord::Base; has_many :comments; end
  Post.attr_readonly(*readonly) if readonly.any?
  ops = {
    "increment!" => ->(p) { p.increment!(:views) }, "increment! touch: true" => ->(p) { p.increment!(:views, touch: true) }, "increment! touch: :seen_at" => ->(p) { p.increment!(:views, touch: :seen_at) },
    "increment! touch: time" => ->(p) { p.increment!(:views, touch: { time: Time.utc(2021) }) }, "decrement! touch: true" => ->(p) { p.decrement!(:views, touch: true) },
    "touch" => ->(p) { p.touch }, "touch seen_at" => ->(p) { p.touch(:seen_at) }, "touch_later" => ->(p) { Post.transaction { p.touch_later }; nil },
    "update_counters" => ->(p) { Post.update_counters(p.id, views: 1, touch: true) }, "Post.increment_counter" => ->(p) { Post.increment_counter(:views, p.id, touch: true) },
    "relation.update_counters" => ->(p) { Post.where(id: p.id).update_counters(views: 1, touch: true) }, "touch_all" => ->(p) { Post.touch_all }, "reset_counters" => ->(p) { Post.reset_counters(p.id, :comments, touch: true) },
    "update" => ->(p) { p.update!(lock_version: p.lock_version, views: 9) }, "update_columns" => ->(p) { p.update_columns(comments_count: 5, touch: true) },
  }
  { "counter_cache" => { counter_cache: true }, "touch" => { touch: true }, "counter_cache and touch" => { counter_cache: true, touch: true }, "counter_cache and touch seen_at" => { counter_cache: true, touch: :seen_at } }.each do |name, options|
    klass = ->(p) { c = Class.new(ActiveRecord::Base) { self.table_name = "comments"; def self.name = "Comment"; belongs_to :post, **options }; c }
    ops["create with #{name}"] = ->(p) { klass.(p).create!(post: p); nil }
    ops["create by id with #{name}"] = ->(p) { klass.(p).create!(post_id: p.id); nil }
    ops["destroy with #{name}"] = ->(p) { c = klass.(p); DB_INSERT.(p); c.last.destroy; nil }
  end
  DB_INSERT = ->(p) { ActiveRecord::Base.connection.execute("INSERT INTO comments (post_id) VALUES (#{p.id})") } unless defined?(DB_INSERT)
  ops.each do |name, op|
    ActiveRecord::Base.connection.execute("DELETE FROM posts"); ActiveRecord::Base.connection.execute("DELETE FROM comments")
    ActiveRecord::Base.connection.execute("INSERT INTO posts (id, views, comments_count, updated_at, lock_version) VALUES (1, 1, 1, '2020-01-01 00:00:00', 0)")
    post = Post.find(1)
    result = begin r = op.(post); r.is_a?(ActiveRecord::Base) ? "self" : r.inspect; rescue => e; "#{e.class} #{e.message[0, 60]}"; end
    state = ->(p) { [p.views, p.comments_count, p.updated_at == OLD ? "old" : (p.updated_at ? "touched" : "nil"), p.seen_at ? "seen" : "-", p.lock_version] }
    puts "readonly #{label} | #{name}: #{result} | row #{state.(Post.find(1)).inspect} | record #{state.(post).inspect} changed #{post.changed.inspect}"
  end
end
