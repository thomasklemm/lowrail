# Cost of attribute_names, a reset, a subclass and new. Run base, the fix, base again.
require "active_support/all"; require "active_record"
require "objspace"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.create_table(:users) { |t| t.string :name; 10.times { |i| t.string "c#{i}" } }
class User < ActiveRecord::Base; end
User.new; User.attribute_names
def alloc = (GC.disable; a = GC.stat(:total_allocated_objects); yield; r = GC.stat(:total_allocated_objects) - a; GC.enable; r)
def ns(n) = 9.times.map { t = Process.clock_gettime(1); yield n; (Process.clock_gettime(1) - t) * 1e9 / n }.min.round(1)
loop1 = ->(n) { i = 0; while i < n; User.attribute_names; i += 1; end }
loop1.(1000)
al = alloc { loop1.(1_000_000) }
GC.start
rel = alloc { 1000.times { User.send(:reload_schema_from_cache) } } / 1000.0
relns = ns(2000) { |n| n.times { User.send(:reload_schema_from_cache) } }
sub = ns(300) { |n| n.times { Class.new(User) } }
v = User.instance_variable_get(:@attribute_names)
User.new; User.attribute_names
puts "attribute_names #{ns(3_000_000, &loop1)} ns, #{al} objects in 1,000,000 calls; reset #{(relns / 1000).round(2)} us, #{rel} objects; Class.new(User) #{(sub / 1000).round} us; cell #{v.is_a?(Module) ? ObjectSpace.memsize_of(ActiveSupport::Ractors::Cell.new) : 0} bytes; new #{ns(100_000) { |n| n.times { User.new } }} ns"
