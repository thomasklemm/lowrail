# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "activerecord_unittest")
conn = ActiveRecord::Base.lease_connection

class Pgc1Item < ActiveRecord::Base
  self.table_name = "_pgc1_bench_items"
end

# Warm schema, type map, and prepared statements
Pgc1Item.find(1)
conn.select_all("SELECT id FROM _pgc1_bench_items WHERE id = 1")
conn.select_all("SELECT id, i1, t1, v1, created_at FROM _pgc1_bench_items WHERE id = 1")
conn.select_all("SELECT * FROM _pgc1_bench_items WHERE id = 1")
Pgc1Item.limit(20).to_a
Pgc1Item.limit(20).pluck(:id)

tm = conn.send(:type_map)
sample = conn.raw_connection.exec("SELECT * FROM _pgc1_bench_items LIMIT 1")
COL_OIDS = (0...sample.nfields).map { |i| [sample.ftype(i), sample.fmod(i)] }.freeze
sample.clear

UpstreamBench.report("fetch_result_type_21cols") do
  i = 0
  n = COL_OIDS.size
  while i < n
    pair = COL_OIDS[i]
    tm.fetch_result_type(pair[0], pair[1])
    i += 1
  end
end

UpstreamBench.report("select_all_1col") do
  conn.select_all("SELECT id FROM _pgc1_bench_items WHERE id = 1")
end

UpstreamBench.report("select_all_5cols") do
  conn.select_all("SELECT id, i1, t1, v1, created_at FROM _pgc1_bench_items WHERE id = 1")
end

UpstreamBench.report("select_all_21cols") do
  conn.select_all("SELECT * FROM _pgc1_bench_items WHERE id = 1")
end

UpstreamBench.report("find_21cols") do
  Pgc1Item.find(1)
end

UpstreamBench.report("load_20_21cols") do
  Pgc1Item.limit(20).to_a
end

UpstreamBench.report("pluck_20") do
  Pgc1Item.limit(20).pluck(:id)
end
