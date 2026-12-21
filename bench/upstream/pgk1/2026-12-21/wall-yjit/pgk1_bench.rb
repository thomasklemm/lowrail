# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(
  adapter: "postgresql",
  database: "activerecord_unittest",
  username: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql"),
  prepared_statements: true
)

conn = ActiveRecord::Base.lease_connection
conn.select_all("SELECT 1")

UpstreamBench.report("skip_verification?") { conn.send(:skip_verification?, allow_retry: true, reconnectable: true) }
UpstreamBench.report("select_all (uncached)") { conn.select_all("SELECT 1") }
