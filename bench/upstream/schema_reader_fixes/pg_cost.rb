# Time of one single read, best of 5 batches of 300, in a database with 300 schemas of 50 tables. Not an A/A-controlled benchmark.
require "active_record"; O = { adapter: "postgresql", host: ENV["PGHOST"], username: "user" }
ActiveRecord::Base.establish_connection(O.merge(database: "postgres")); c = ActiveRecord::Base.lease_connection
unless c.select_value("SELECT 1 FROM pg_database WHERE datname = 'cost_tpg'")
  c.execute("CREATE DATABASE cost_tpg"); fresh = true
end
ActiveRecord::Base.establish_connection(O.merge(database: "cost_tpg")); c = ActiveRecord::Base.lease_connection
if fresh
  300.times { |s| c.execute("CREATE SCHEMA s#{s};" + (0...50).map { |t| "CREATE TABLE s#{s}.t#{t} (id bigserial PRIMARY KEY, a text, b int)" }.join(";")) }
  c.execute("VACUUM ANALYZE")
end
c.schema_search_path = "s7, public"
%i[columns primary_keys].each { |m| best = 5.times.map { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); 300.times { c.public_send(m, "t9") }; (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t) / 300 * 1e6 }.min; puts "#{m}: #{best.round} us" }
