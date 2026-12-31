# Objects and CPU time of new, and of dup for unsaved and loaded records. Best of 7.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.lease_connection.create_table(:docs) { |t| 10.times { |i| t.string "s#{i}" }; 4.times { |i| t.integer "i#{i}" }; t.datetime :at }
ActiveRecord::Base.lease_connection.create_table(:notes) { |t| 10.times { |i| t.string "s#{i}" }; 4.times { |i| t.integer "i#{i}" }; t.json :meta }
class Doc < ActiveRecord::Base; end
class Note < ActiveRecord::Base; end
plain = 5.times.to_h { |i| ["s#{i}", "v#{i}"] }.merge("i0" => 1)
json = plain.merge("meta" => { "tags" => %w[a b], "n" => { "x" => 1 } })
read = ->(r) { r.attributes; r }
cases = {
  "new" => -> { Doc.new(plain) }, "dup unsaved" => Doc.new(plain).then { |d| -> { d.dup } }, "dup unsaved, all read" => read.(Doc.new(plain)).then { |d| -> { d.dup } },
  "dup loaded, all read" => (Doc.create!(plain); read.(Doc.first)).then { |d| -> { d.dup } },
  "json: new" => -> { Note.new(json) }, "json: dup unsaved" => Note.new(json).then { |d| -> { d.dup } }, "json: dup unsaved, all read" => read.(Note.new(json)).then { |d| -> { d.dup } },
  "json: dup unsaved, all read, copy read" => read.(Note.new(json)).then { |d| -> { d.dup.meta } }, "json: dup loaded, all read" => (Note.create!(json); read.(Note.first)).then { |d| -> { d.dup } },
}
cases.each do |name, op|
  2000.times { op.() }
  GC.start; GC.disable; a = GC.stat(:total_allocated_objects); 500.times { op.() }; a = GC.stat(:total_allocated_objects) - a; GC.enable
  t = 7.times.map { GC.start; s = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); 5000.times { op.() }; (Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - s) / 5000 * 1e6 }.min
  puts format("%-40s %6.1f objects %7.2f us", name, a / 500.0, t)
end
