# frozen_string_literal: true

require "json"
require ENV.fetch("CENSUS_CPU_EXT")

# Compare traversal only. Both controls retain all names, as for a full SELECT.
class Slots
  attr_reader :indexes

  def initialize(size)
    @indexes = Array.new(size) { |i| ["column_#{i}", i] }.to_h.freeze
    @present = Array.new(size, true)
  end

  def index_for_name(name) = indexes[name]
  def row_keys = indexes.keys

  def by_name
    row_keys.keep_if { |name| @present[index_for_name(name)] }
  end

  def by_pair
    keys = []
    indexes.each_pair { |name, slot| keys << name if @present[slot] }
    keys
  end
end

def price(call, n)
  run = ->(interval) { CensusCpu.measure(41231, interval) { n.times { call.call } } }
  run.call(0)
  GC.start
  GC.disable
  before = RubyVM::YJIT.runtime_stats if RubyVM::YJIT.enabled?
  result = run.call(8192)
  if before
    after = RubyVM::YJIT.runtime_stats
    result[:jit_flat] = %i[compiled_iseq_count compiled_block_count invalidation_count].all? { before.fetch(_1) == after.fetch(_1) }
  end
  result.merge(ir: result.fetch(:work_ir).fdiv(n))
ensure
  GC.enable
end

rows = [5, 6, 30, 100].map do |width|
  slots = Slots.new(width)
  raise unless slots.by_name == slots.by_pair
  [width, *%i[by_name by_pair].map { |method| price(slots.method(method), 2000) }]
end
puts JSON.generate(ruby: RUBY_DESCRIPTION, rows: rows)
