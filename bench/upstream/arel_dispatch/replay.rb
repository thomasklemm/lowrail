# frozen_string_literal: true

require "json"
require File.join(ENV.fetch("RAILS_TREE"), "activerecord/lib/arel/visitors/visitor")

class Replay < Arel::Visitors::Visitor
  def initialize
    @dispatch = self.class.build_dispatch_cache
  end

  def walk(nodes, collector)
    nodes.each { |node| visit(node, collector) }
  end

  if File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "empty"
    private def visit(object, collector = nil) = collector
  end
end

visitor = Replay.new
collector = Object.new
objects = {}
JSON.parse(File.read(ENV.fetch("TRACE"))).fetch("rows").group_by { _1.fetch("workload") }.each do |name, twins|
  next unless ENV.fetch("PAGES").split(",").include?(name)
  raise name unless twins.size == 2 && twins.first == twins.last
  nodes = twins.first.fetch("nodes").map do |type, method, kind|
    raise kind if kind == "NilClass"
    raise method unless /\Avisit_\w+\z/.match?(method)
    objects[type] ||= begin
      node = Class.new.new
      visitor.send(:dispatch)[node.class] = method.to_sym
      Replay.class_eval("private def #{method}(object, collector) = collector") unless Replay.private_method_defined?(method)
      node
    end
  end
  UpstreamBench.report(name.tr(" ", "_")) { visitor.walk(nodes, collector) }
end
