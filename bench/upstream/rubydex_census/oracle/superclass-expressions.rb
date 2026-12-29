$:.unshift File.join(ARGV[0], "lib"); require "rubydex"; require "prism"
{ "constant" => "module Host; S = Struct.new(:a) { def x; end }; end", "superclass" => "module Host; class S < Struct.new(:a) { def x; end }; end; end" }.each do |k, s|
  g = Rubydex::Graph.new; g.index_source("file:///a.rb", s, "ruby"); g.resolve
  puts "#{k}: #{g.declarations.map(&:name).grep(/x\(/)}"
end
class V < Prism::Visitor
  attr_reader :n
  def initialize = (@n = Hash.new(0); super())
  def visit_class_node(c)
    s = c.superclass
    if s && !s.is_a?(Prism::ConstantReadNode) && !s.is_a?(Prism::ConstantPathNode)
      @n[:expression] += 1
      @n[:block] += 1 if s.is_a?(Prism::CallNode) && s.block
      consts = []; q = s.is_a?(Prism::CallNode) ? [s.arguments, (s.receiver unless s.receiver.is_a?(Prism::ConstantReadNode) || s.receiver.is_a?(Prism::ConstantPathNode))].compact : [s]
      while (x = q.shift); (consts << x.slice) && next if x.is_a?(Prism::ConstantReadNode) || x.is_a?(Prism::ConstantPathNode); q.concat(x.compact_child_nodes); end
      @n[:skipped_constants] += consts.size
    end
    super
  end
end
v = V.new; files = Dir.glob(".corpus/rdx-*/**/*.{rb,rake}").select { File.file?(_1) }
files.each { v.visit(Prism.parse_file(_1).value) }
puts "20 apps, #{files.size} files: #{v.n}"
