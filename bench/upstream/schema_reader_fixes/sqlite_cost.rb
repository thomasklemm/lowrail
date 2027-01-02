require "active_record"; require "sqlite3"; require "stringio"; require "active_record/schema_dumper"
AR = ActiveRecord::Base; AR.establish_connection(adapter: "sqlite3", database: ":memory:"); c = AR.lease_connection
n = (ARGV[0] || 2000).to_i
n.times { |i| c.execute("CREATE TABLE table_#{i} (id integer PRIMARY KEY AUTOINCREMENT NOT NULL, \"name\" varchar, \"parent_id\" integer, n integer)"); 3.times { |j| c.execute("CREATE INDEX index_table_#{i}_#{j} ON table_#{i} (#{%w[name parent_id n][j]})") } }
def best(k = 5) = k.times.map { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); yield; (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t) * 1000 }.min.round(2)
q = 0; ActiveSupport::Notifications.subscribe("sql.active_record") { q += 1 }
one = best(50) { c.columns("table_7") }; oi = best(50) { c.indexes("table_7") }
q = 0; ActiveRecord::SchemaDumper.dump(AR.connection_pool, StringIO.new); dq = q
puts "#{n} tables: columns(one) #{one} ms, indexes(one) #{oi} ms, dump #{best(3) { ActiveRecord::SchemaDumper.dump(AR.connection_pool, StringIO.new) }} ms in #{dq} statements"
