# frozen_string_literal: true

require "arel/collectors/bind"
require "arel/collectors/sql_string"
require "arel/collectors/composite"
require ENV.fetch("CENSUS_CPU_EXT")
require "json"

def query(prepared, size)
  c = Arel::Collectors::Composite.new(Arel::Collectors::SQLString.new, Arel::Collectors::Bind.new)
  c.retryable = true unless prepared.nil?
  c.preparable = true if prepared
  size.times { c << "x" }
  c.value
end

def measure(prepared, size)
  CensusCpu.measure(41231, 1 << 29) { 500.times { query(prepared, size) } }.fetch(:work_ir) / 500.0
end

GC.disable
prepared = true
case ARGV.first
when "cache-first" then query(false, 14)
when "prepared-first" then 20.times { query(true, 17) }; query(false, 14)
when "only" then nil
when "cache-only" then prepared = false
when "no-flags" then prepared = nil
else raise
end
100.times { query(prepared, 17) }
puts JSON.generate([0, 1, 17, 40].to_h { |n| measure(prepared, n); [n, measure(prepared, n)] })
