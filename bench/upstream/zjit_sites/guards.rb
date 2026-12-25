# frozen_string_literal: true

IDEAL = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"

class Association
  class Promise; end
  def initialize(target) = @target = target
  def target
    @target = @target.value if @target.is_a?(Promise)
    @target
  end
end

targets = Array.new(12) { Class.new.new }
targets.fill(targets.first) if IDEAL
associations = targets.map { Association.new(_1) }
UpstreamBench.report("promise") { associations.each { |association| association.target } }

class Row
  UNSET = Module.new.freeze
  def self.key_at?(row, index) = index < row.size && !UNSET.equal?(row[index])
end

row = [1]
probe = -> { Row.key_at?(row, 0) }
5.times do
  1000.times { probe.call } unless IDEAL
  mod = Module.new
  def mod.helper = 1
end
UpstreamBench.report("sentinel", &probe)
