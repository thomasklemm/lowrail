# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "activerecord_unittest")
conn = ActiveRecord::Base.lease_connection
raise if conn.query_cache_enabled
raise unless conn.exec_query("SELECT 1").rows == [[1]] && conn.select_all("SELECT 1").rows == [[1]]

UpstreamBench.report("skip_verification?") { conn.send(:skip_verification?, allow_retry: true, reconnectable: true) }
UpstreamBench.report("select_all") { conn.select_all("SELECT 1") }
if ENV["EXTRA_QUERIES"]
  ActiveRecord.deprecator.silenced = true
  conn.execute("CREATE TEMP TABLE pgk1 (id serial PRIMARY KEY)")
  sql = "INSERT INTO pgk1 DEFAULT VALUES"
  raise unless conn.insert(sql, returning: "id") == 1 && conn.exec_insert(sql, returning: "id").rows == [[2]]
  UpstreamBench.report("exec_query") { conn.exec_query("SELECT 1") }
  UpstreamBench.report("insert") { conn.insert(sql, returning: "id") }
  UpstreamBench.report("exec_insert") { conn.exec_insert(sql, returning: "id") }
end
