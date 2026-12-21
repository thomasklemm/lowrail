# frozen_string_literal: true

require "pg"

conn = PG.connect(
  dbname: "activerecord_unittest",
  user: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql")
)
conn.prepare("s1", "SELECT $1::int")
PARAMS = ["1"].freeze

UpstreamBench.report("exec_prepared (1 param)") { conn.exec_prepared("s1", PARAMS).clear }
UpstreamBench.report("send_query_prepared (1 param)") do
  conn.send_query_prepared("s1", PARAMS)
  while (r = conn.get_result)
    r.clear
  end
end
UpstreamBench.report("exec_params (1 param)") { conn.exec_params("SELECT $1::int", PARAMS).clear }
