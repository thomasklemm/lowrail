# frozen_string_literal: true

require "pg"

conn = PG.connect(
  dbname: "activerecord_unittest",
  user: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql")
)
conn.prepare("s1", "SELECT $1::int")
conn.enter_pipeline_mode

PARAMS = ["1"].freeze
BATCH = 50

UpstreamBench.report("pipeline 50x send_query_prepared") do
  BATCH.times { conn.send_query_prepared("s1", PARAMS) }
  conn.pipeline_sync
  loop do
    r = conn.get_result
    break if r.nil? && conn.pipeline_status != PG::PQ_PIPELINE_ON
    if r
      status = r.result_status
      r.clear
      break if status == PG::PGRES_PIPELINE_SYNC
    end
  end
end

UpstreamBench.report("pipeline 50x send_query_params") do
  BATCH.times { conn.send_query_params("SELECT $1::int", PARAMS) }
  conn.pipeline_sync
  loop do
    r = conn.get_result
    break if r.nil? && conn.pipeline_status != PG::PQ_PIPELINE_ON
    if r
      status = r.result_status
      r.clear
      break if status == PG::PGRES_PIPELINE_SYNC
    end
  end
end
