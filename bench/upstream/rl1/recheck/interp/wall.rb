require_relative "../2026-12-21/rl1_bench"

late_alias = ActiveRecord::Result.new(COLS[0...-1] + ["other"], [ROW_1])
UpstreamBench.report("_load_from_sql (last column aliased)") { Rl1Item._load_from_sql(late_alias) }
