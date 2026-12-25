# frozen_string_literal: true

IDEAL = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"

class Where
  def initialize = @predicates = []
  private attr_reader :predicates
  if IDEAL
    def empty?(...) = predicates.empty?
  else
    def empty?(...) = predicates.empty?(...)
  end
end

clause = Where.new
UpstreamBench.report("forward") { clause.empty? }

class Lookup
  def initialize(nodes) = @dispatch = nodes.to_h { |node| [node.class, :handler] }.compare_by_identity
  def visit(object) = @dispatch[object.class]
end

nodes = Array.new(24) { Class.new.new }
lookup = Lookup.new(nodes)
nodes.fill(nodes.first) if IDEAL
UpstreamBench.report("lookup") { nodes.each { |node| lookup.visit(node) } }
