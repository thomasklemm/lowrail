# A middle column is dropped and the model reset by another thread at POINT of a load; the loading thread then makes a record, as User.new does.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "file:x#{$$}?mode=memory&cache=shared", pool: 6); ActiveRecord::Schema.verbose = false
CONN = ActiveRecord::Base.lease_connection
def try(point, define)
  ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :a; t.string :b; t.string :c; t.string :d } }
  CONN.schema_cache.clear!
  k = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "User" }
  reset = nil
  spawn = -> { reset ||= (CONN.remove_column(:users, :b); Thread.new { k.reset_column_information }.tap { |t| Thread.pass until t.stop? }) }
  k.define_singleton_method(:load_schema!) { spawn.() if point == :before; super(); spawn.() if point == :after }
  k.define_singleton_method(:type_for_column) { |c| spawn.() if point == :columns_read; super(c) }
  # the loading thread goes on from the load to the attribute methods before the reset gets the monitor
  k.define_singleton_method(:load_schema) { r = super(); k.instance_variable_get(:@load_schema_monitor).synchronize { } ; r }
  if define then k.instance_variable_get(:@load_schema_monitor).synchronize { k.load_schema; k.define_attribute_methods } else k.load_schema end
  reset.join
  id = k.create!(a: "A", c: "C", d: "D").id
  u = k.find(id)
  "generated_stale=#{k.method_defined?(:b)} a=#{(u.a rescue $!.class)} c=#{(u.c rescue $!.class)} d=#{(u.d rescue $!.class)} b=#{(u.b.inspect rescue $!.class)} attributes=#{u.attributes.except("id").values.join}"
end
[[:columns_read,true],[:before,false],[:after,false],[:before,true],[:after,true]].each { |a| puts "#{ENV["T"].ljust(8)} #{a.inspect.ljust(16)} #{5.times.map { try(*a) }.tally}" }
