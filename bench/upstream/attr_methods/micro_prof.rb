# micro.rb with the timed block under StackProf (cpu, 50 µs); DUMP=path.
# Defines attribute methods on fresh models (schema already loaded), the per-worker lazy cost.
require "bundler/setup"
require "active_record"
require "objspace"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false
COLS = Integer(ENV.fetch("COLS", "15"))
ActiveRecord::Schema.define do
  create_table :widgets do |t|
    COLS.times { |i| t.public_send(%i[string integer datetime boolean decimal text][i % 6], "col_#{i}") }
    t.timestamps
  end
end
N = Integer(ENV.fetch("N", "200"))
def fresh_models(n)
  Array.new(n) do
    Class.new(ActiveRecord::Base) do
      self.table_name = "widgets"
      def self.name = "Widget"
    end.tap { _1.send(:load_schema) }
  end
end
fresh_models(5).each(&:define_attribute_methods) # warm shared caches
models = fresh_models(N)
attrs = models.first.attribute_names.size
GC.start; GC.disable
if ENV["TRACE"]
  ObjectSpace.trace_object_allocations_start
end
o = GC.stat(:total_allocated_objects)
t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
StackProf.run(mode: :cpu, interval: 50, raw: true, out: ENV.fetch("DUMP")) { models.each(&:define_attribute_methods) }
cpu = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t
objs = GC.stat(:total_allocated_objects) - o
puts format("attrs/model=%d models=%d cpu=%.1fms objs/attr=%.1f us/attr=%.2f", attrs, N, cpu * 1000, objs.fdiv(N * attrs), cpu * 1e6 / (N * attrs))
if ENV["TRACE"]
  ObjectSpace.trace_object_allocations_stop
  h = Hash.new(0)
  ObjectSpace.each_object { |x| f = ObjectSpace.allocation_sourcefile(x) or next; h["#{f.sub(%r{.*/rails-[^/]+/}, "")}:#{ObjectSpace.allocation_sourceline(x)} #{x.class}"] += 1 rescue nil }
  h.sort_by { -_2 }.first(25).each { |k, v| puts format("%6.2f %s", v.fdiv(N * attrs), k) }
end
