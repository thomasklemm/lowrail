# frozen_string_literal: true

# Controls are optimistic substitutes, not proposed source changes.
IDEAL = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"
require File.join(ENV.fetch("LOWRAIL_RAILS"), "activerecord/lib/arel/collectors/composite")

class Sink
  attr_accessor :retryable
  def <<(part) = self
end

if IDEAL
  class Arel::Collectors::Composite
    def <<(part)
      @left << part
      @right << part
      self
    end
  end
end

collectors = Array.new(2) do |i|
  collector = Arel::Collectors::Composite.new(Sink.new, Sink.new)
  collector.retryable = true
  collector.preparable = true if i.zero?
  collector
end
UpstreamBench.report("append") { collectors.each { |c| c << " AND " } }

class Model
  TABLE = Object.new
  if IDEAL
    def self.loaded_mapped_table = TABLE
  else
    def self.loaded_mapped_table = @loaded_mapped_table
  end
end

models = Array.new(12) do |i|
  model = Class.new(Model)
  model.instance_variable_set("@memo#{i}", true)
  model.instance_variable_set(:@loaded_mapped_table, Model::TABLE)
  model
end
models.each { |model| 500.times { model.loaded_mapped_table } }
UpstreamBench.report("table") { models.each { |model| model.loaded_mapped_table } }

class Visitor
  private def first(node, collector) = collector
  private def second(node, collector) = collector

  if IDEAL
    def visit(name, node, collector) = first(node, collector)
  else
    def visit(name, node, collector) = send(name, node, collector)
  end
end

visitor = Visitor.new
names = %i[first second]
node = Object.new
collector = Object.new
UpstreamBench.report("visit") { names.each { |name| visitor.visit(name, node, collector) } }
