# Fibers: the outermost load of one fiber ends while another fiber of the same thread is still loading. LEVEL=thread|fiber
require_relative "common"
require "monitor"
ActiveSupport::IsolatedExecutionState.isolation_level = ENV["LEVEL"].to_sym if ENV["LEVEL"]
sqlite; users; ActiveRecord::Base.lease_connection.create_table(:posts) { |t| t.string :title }
ActiveRecord::Base.schema_cache.tap { |c| c.add("users"); c.add("posts") }
m = Monitor.new; m.enter; own = Fiber.new { m.mon_owned? }.resume
class User < ActiveRecord::Base; end
class Admin < User; end
class Post < ActiveRecord::Base; end
Post.define_singleton_method(:load_schema!) { super(); Fiber.yield }
User.define_singleton_method(:load_schema!) { super(); (Admin.column_names; Fiber.yield; raise "load failed") if equal?(User) }
a = Fiber.new { Post.column_names }; b = Fiber.new { User.column_names rescue $!.message }
a.resume; b.resume; a.resume; r = b.resume
puts "#{NAME} isolation #{ActiveSupport::IsolatedExecutionState.isolation_level}, monitor owned by other fibers of the thread: #{own}; load of User: #{r}; Admin still loaded: #{!!Admin.current_schema_context}"
