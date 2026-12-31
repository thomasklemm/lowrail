# Objects and CPU time of dup for a loaded record. W is the number of columns.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
W = Integer(ENV["W"])
ActiveRecord::Base.connection.create_table(:users) { |t| W.times { |i| t.string "c#{i}" } }
class User < ActiveRecord::Base; end
User.create!(W.times.to_h { |i| ["c#{i}", "v"] }); u = User.first
10_000.times { u.dup }
GC.start; GC.disable
a = GC.stat(:total_allocated_objects); 1000.times { u.dup }; a = GC.stat(:total_allocated_objects) - a
GC.enable
best = 7.times.map { GC.start; t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); 20_000.times { u.dup }; (Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t) / 20_000 * 1e6 }.min
puts format("%.1f objects %.2f us", a / 1000.0, best)
