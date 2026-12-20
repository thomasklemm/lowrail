# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "activerecord_unittest")
conn = ActiveRecord::Base.lease_connection
sql = "SELECT id, i1, i2, i3, i4, i5, t1, t2, t3, t4, t5, v1, v2, v3, v4, v5, b1, b2, n1, created_at, 'x'::char(1) AS last_col FROM _pgc1_bench_items WHERE id = 1"

conn.select_all(sql)
tm = conn.send(:type_map)
sample = conn.raw_connection.exec(sql)
last_oid = sample.ftype(sample.nfields - 1)
nfields = sample.nfields
sample.clear
raise "expected 21 cols, got #{nfields}" unless nfields == 21

# Only column 20 uses bpchar (1042), so every call hits columns 0..19 then misses on column 20.
tm.register_type(last_oid) { |*| nil }

# Warmup
200.times { conn.select_all(sql) }

n = 2000
GC.start
GC.disable
o0 = GC.stat(:total_allocated_objects)
n.times { conn.select_all(sql) }
o1 = GC.stat(:total_allocated_objects)
GC.enable

t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
n.times { conn.select_all(sql) }
t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)

puts format("worst_case_last_col_nil_21cols oid=%d objs=%.2f us_per_call=%.2f", last_oid, (o1 - o0).to_f / n, (t1 - t0) * 1e6 / n)
