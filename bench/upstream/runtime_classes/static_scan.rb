# frozen_string_literal: true

# Static list of calls that create classes, change method tables or drop caches when they run inside a method
# body, over installed gems and a Rails checkout. A match says the code exists, not that a request reaches it.
#   ruby static_scan.rb OUT.tsv DIR...
require "prism"

class Scan < Prism::Visitor
  DEFINERS = %i[define_method alias_method class_eval class_exec module_eval module_exec attr_accessor attr_reader
    attr_writer remove_method undef_method].freeze
  MIXINS = %i[include prepend extend refine using].freeze
  CONSTS = %i[const_set remove_const].freeze
  HOOKS = %i[included extended inherited prepended method_added].freeze
  attr_reader :hits

  def initialize
    super
    @hits = []
    @defs = []
  end

  def visit_def_node(node)
    # `def obj.x` on anything but self, inside a method, is a singleton method on an instance.
    hit("def_on_object", node) if @defs.any? && node.receiver && !node.receiver.is_a?(Prism::SelfNode)
    hit("nested_def", node) if @defs.any? && !node.receiver
    @defs.push(node)
    super
    @defs.pop
  end

  def visit_singleton_class_node(node)
    hit("class_shift", node) if @defs.any?
    super
  end

  def visit_call_node(node)
    if @defs.any? && !HOOKS.include?(@defs.first.name)
      kind = classify(node)
      hit(kind, node) if kind
    end
    super
  end

  private

  def classify(node)
    receiver = node.receiver
    case node.name
    when :extend then "extend" if node.arguments
    when :define_singleton_method, :singleton_class then node.name.to_s
    when :new
      name = receiver.slice if receiver.is_a?(Prism::ConstantReadNode) || receiver.is_a?(Prism::ConstantPathNode)
      "#{name.delete_prefix("::")}.new" if name && %w[Class Module Struct OpenStruct SimpleDelegator].include?(name.delete_prefix("::"))
    when :define
      "Data.define" if receiver&.slice == "Data"
    when :DelegateClass then "DelegateClass"
    when :remove_instance_variable then "remove_instance_variable"
    when :instance_variable_set
      # A computed name can grow a class's shape tree.
      first = node.arguments&.arguments&.first
      "instance_variable_set" unless first.nil? || first.is_a?(Prism::SymbolNode) || first.is_a?(Prism::StringNode)
    when *DEFINERS then node.name.to_s
    when *MIXINS then node.name.to_s if node.arguments
    when *CONSTS then node.name.to_s
    end
  end

  def hit(kind, node)
    @hits << [kind, node.location.start_line, @defs.first&.name, node.slice.lines.first.strip[0, 140]]
  end
end

out, *dirs = ARGV
File.open(out, "w") do |file|
  dirs.each do |dir|
    Dir[File.join(dir, "**/*.rb")].sort.each do |path|
      relative = path.delete_prefix(dir.chomp("/") + "/")
      next if relative.match?(%r{(\A|/)(test|spec|tests|specs|features|benchmarks?|generators|tasks|vendor|sorbet|rbi)/})
      scan = Scan.new
      Prism.parse_file(path).value.accept(scan)
      scan.hits.each { |hit| file.puts [File.basename(dir), relative, *hit].join("\t") }
    end
  end
end
