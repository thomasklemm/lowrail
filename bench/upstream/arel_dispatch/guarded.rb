# frozen_string_literal: true

require "json"
require File.join(ENV.fetch("LOWRAIL_RAILS"), "activerecord/lib/arel/visitors/visitor")

class Replay < Arel::Visitors::Visitor
  def initialize = @dispatch = self.class.build_dispatch_cache
  def walk(nodes, collector) = nodes.each { |node| visit(node, collector) }
end

tree = ENV.fetch("UPSTREAM_BENCH_TREE")
width = { "base" => 0, "one" => 1, "three" => 3 }.fetch(File.basename(tree))
pages = %w[edit supervisors].zip(["GET casa case edit", "GET supervisors"]).to_h
traces = %w[a a2].map do |twin|
  rows = JSON.parse(File.read(File.join(File.dirname(tree), twin, "casa.json"))).fetch("rows")
  pages.transform_values do |page|
    requests = rows.find { _1.fetch("workload") == page }.fetch("requests")
    raise page unless requests.size == 5 && requests.uniq.one?
    requests.first
  end
end
raise "different twins" unless traces.first == traces.last
hot = traces.first.values.flatten(1).map(&:last).tally.sort_by { |_, n| -n }.take(3).map(&:first)
raise unless hot == %w[visit_Arel_Attributes_Attribute visit_Arel_Nodes_Equality visit_ActiveModel_Attribute]
source = File.read(File.join(ENV.fetch("LOWRAIL_RAILS"), "activerecord/lib/arel/visitors/visitor.rb"))
body = source.lines[33..48].join
raise unless body.include?("def visit(") && body.include?("send dispatch_method, object, collector")
guards = hot.take(width).map { |name| "return #{name}(object, collector) if dispatch_method.equal?(:#{name})" }
Replay.class_eval(body.sub("send dispatch_method, object, collector", (guards + ["send dispatch_method, object, collector"]).join("\n")))
Replay.send(:private, :visit)
visitor = Replay.new
objects = {}
collector = Object.new
traces.last.merge("miss" => Array.new(400) { |i| i.even? ? ["ValuesList", "visit_Arel_Nodes_ValuesList"] : ["BindParam", "visit_Arel_Nodes_BindParam"] }).each do |page, sequence|
  nodes = sequence.map do |type, name|
    raise unless /\Avisit_\w+\z/.match?(name)
    node = objects[type] ||= Class.new.new
    dispatch = visitor.send(:dispatch)
    raise unless dispatch.fetch(node.class) { dispatch[node.class] = name.to_sym } == name.to_sym
    Replay.class_eval("private def #{name}(object, collector) = collector") unless Replay.private_method_defined?(name)
    node
  end
  UpstreamBench.report(page) { visitor.walk(nodes, collector) }
end
