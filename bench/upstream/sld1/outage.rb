# Threads use a parent and its subclass for the first time while connections fail. Nothing is held or slowed down in Rails.
# refused: PostgreSQL refuses new connections to the database for the first 0 to 40 ms, then accepts them again.
# pool: 2 connections, 12 threads, checkout_timeout 0.1 s; each thread keeps its connection for a 60 ms query.
# Each thread repeats its request until it works. Usage: DB=postgresql outage.rb refused|pool MODELS
require "active_support/all"; require "active_record"
CASE = ARGV[0]; N = Integer(ARGV[1]); $stdout.sync = true
Admindb = Class.new(ActiveRecord::Base) { self.abstract_class = true; def self.name = "Admindb" }
Admindb.establish_connection(adapter: "postgresql", database: "postgres")
ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "hooks_race", pool: CASE == "pool" ? 2 : 20, checkout_timeout: CASE == "pool" ? 0.1 : 5)
ActiveRecord::Schema.verbose = false
ActiveRecord::Base.connection_pool.with_connection { |c| c.create_table(:dl_users, force: true) { |t| t.string :type; t.string :name } }
def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
def accept(on)
  Admindb.lease_connection.execute("ALTER DATABASE hooks_race ALLOW_CONNECTIONS #{on}")
end
errors = Hash.new(0)
N.times do |i|
  %i[Admin User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; self.table_name = 'dl_users'; end; class Admin < User; end"
  pool = ActiveRecord::Base.connection_pool
  pool.schema_cache.clear!; pool.disconnect!
  accept(false) if CASE == "refused"
  start = Queue.new
  threads = Integer(ENV["THREADS"] || (CASE == "pool" ? 12 : 8)).times.map do |j|
    Thread.new do
      start.pop
      begin
        ActiveRecord::Base.connection_pool.with_connection { |c| c.execute("select pg_sleep(0.06)") } if CASE == "pool" && j > 7
        (j.even? ? User : Admin).new
      rescue => e
        errors[e.class.to_s] += 1
        ActiveRecord::Base.connection_handler.clear_active_connections!
        sleep 0.002
        retry
      ensure
        ActiveRecord::Base.connection_handler.clear_active_connections!
      end
    end
  end
  start.close
  if CASE == "refused"
    sleep rand * 0.04
    accept(true)
  end
  limit = now + Integer(ENV["LIMIT"] || 10)
  threads.each { _1.join([limit - now, 0.001].max) }
  next if threads.none?(&:alive?)
  puts "BLOCKED for #{ENV["LIMIT"] || 10} s at model #{i + 1} of #{N}: #{threads.count(&:alive?)} threads #{errors}"
  threads.select(&:alive?).map { |t| t.backtrace.grep(/active_record/).first(ENV["FULL"] ? 20 : 1).map { |l| l.sub(/.*activerecord[^\/]*\/lib\//, "") } }.tally.each { |lines, n| puts "  #{n} at #{lines.join("\n      ")}" }
  query = Thread.new { ActiveRecord::Base.connection_pool.with_connection { |c| c.select_value("select 1") } rescue $!.class }
  puts "  plain query: #{query.join(5) ? query.value : "stuck"}"
  after = Thread.new { User.new; :works }
  puts "  new request: #{after.join(5) ? after.value : "stuck"}"
  exit!(1)
end
puts "#{N} models, no block #{errors}"
exit!(0)
