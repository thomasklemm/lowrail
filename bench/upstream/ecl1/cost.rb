# Cost of valid? with 1 and 6 encrypted attributes after one load. Run base, base again (A/A), head and the variant.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
ActiveRecord::Schema.define { create_table(:users) { |t| 6.times { |i| t.string "p#{i}", limit: 255 } } }
out = [1, 6].map do |n|
  k = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "User"; encrypts(*n.times.map { :"p#{_1}" }) }
  r = k.new(n.times.to_h { ["p#{_1}", "ok"] }); 3000.times { r.valid? }
  GC.disable
  a = GC.stat(:total_allocated_objects); 100.times { r.valid? }; allocs = (GC.stat(:total_allocated_objects) - a) / 100.0
  GC.enable
  us = 7.times.map { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); 3000.times { r.valid? }; (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t) / 3000 * 1e6 }.min
  s = 5.times.map { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); 200.times { k.new(n.times.to_h { ["p#{_1}", "ok"] }).save! }; (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t) / 200 * 1e6 }.min
  "#{n} attr: valid? #{us.round(2)}us #{allocs.round(1)} objects, create #{s.round}us"
end
puts out.join(" | ")
