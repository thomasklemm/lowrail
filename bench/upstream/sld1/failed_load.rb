# Eight threads use a parent and its subclass for the first time while the load of the schema fails. Nothing is held or slowed down.
# enum: an enum whose column isn't there yet. missing_table: the table isn't there yet.
# After a block, the cause is repaired (column or table added) and a new thread uses the parent with a limit of 5 s.
# Usage: DB=postgresql|mysql2|sqlite3 failed_load.rb enum|missing_table MODELS
require "active_support/all"; require "active_record"; require "tmpdir"
config = { "postgresql" => { adapter: "postgresql", database: "hooks_race" }, "mysql2" => { adapter: "mysql2", database: "activerecord_unittest", username: "rails", socket: ENV["MYSQL_SOCK"] }, "sqlite3" => { adapter: "sqlite3", database: "#{Dir.mktmpdir}/d.sqlite3" } }.fetch(ENV["DB"])
ActiveRecord::Base.establish_connection(config.merge(pool: 20)); ActiveRecord::Schema.verbose = false
CASE = ARGV[0]; N = Integer(ARGV[1]); $stdout.sync = true
c = ActiveRecord::Base.lease_connection
c.drop_table(:dl_users, if_exists: true)
c.create_table(:dl_users) { |t| t.string :type; t.string :name } if CASE == "enum"
def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
errors = Hash.new(0)
N.times do |i|
  %i[Admin User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; self.table_name = 'dl_users'; #{"enum :status, [:a, :b]" if CASE == "enum"}; end; class Admin < User; end"
  c.schema_cache.clear!
  start = Queue.new
  threads = 8.times.map do |j|
    Thread.new do
      start.pop
      (j.even? ? User : Admin).new
    rescue => e
      errors[e.class.to_s] += 1
    ensure
      ActiveRecord::Base.connection_handler.clear_active_connections!
    end
  end
  start.close; limit = now + 10
  threads.each { _1.join([limit - now, 0.001].max) }
  next if threads.none?(&:alive?)
  puts "BLOCKED for 10 s at model #{i + 1} of #{N}: #{threads.count(&:alive?)} threads"
  threads.select(&:alive?).map { |t| t.backtrace.grep(/active_record/).first(ENV["FULL"] ? 20 : 1).map { |l| l.sub(/.*activerecord[^\/]*\/lib\//, "") } }.tally.each { |lines, n| puts "  #{n} at #{lines.join("\n      ")}" }
  CASE == "enum" ? c.add_column(:dl_users, :status, :integer) : c.create_table(:dl_users) { |t| t.string :type }
  c.schema_cache.clear!
  after = Thread.new { User.new; :works }
  puts "  repaired, new request: #{after.join(5) ? after.value : "stuck"}; earlier threads still blocked: #{threads.count(&:alive?)}"
  exit!(1)
end
puts "#{N} models, no block #{errors}"
exit!(0)
