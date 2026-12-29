require "prism"
class C < Prism::Visitor
  attr_reader :n; def initialize = (super; @n = 0)
  def visit_constant_read_node(_) = @n += 1
  def visit_constant_path_node(x) = (@n += 1; super)
end
class S < Prism::Visitor
  attr_reader :sup, :attr, :dyn, :ex; def initialize = (super; @sup = @attr = @dyn = 0; @ex = [])
  def c(x) = (v = C.new; x&.accept(v); v.n)
  def visit_class_node(x)
    if (s = x.superclass) && !s.is_a?(Prism::ConstantReadNode) && !s.is_a?(Prism::ConstantPathNode)
      k = c(s); r = s.is_a?(Prism::CallNode) ? s.receiver : nil
      k -= c(r) if r.is_a?(Prism::ConstantReadNode) || r.is_a?(Prism::ConstantPathNode)
      @sup += k; @ex << s.slice.lines.first.strip[0, 70] if k > 0
    end
    super
  end
  def visit_call_node(x) = (@attr += c(x.arguments) if %i[attr_accessor attr_reader attr_writer attr].include?(x.name); super)
  def visit_constant_path_node(x) = (@dyn += c(x.parent) if x.parent && !x.parent.is_a?(Prism::ConstantReadNode) && !x.parent.is_a?(Prism::ConstantPathNode); super)
end
ARGV.each do |label_dir|
  t = [0, 0, 0]; ex = []; files = 0
  Dir.glob("#{label_dir}/**/*.rb") { |f| next unless File.file?(f); v = S.new; (Prism.parse_file(f).value.accept(v) rescue next); files += 1; t[0] += v.sup; t[1] += v.attr; t[2] += v.dyn; ex.concat(v.ex) }
  puts "#{File.basename(label_dir)} files=#{files} superclass=#{t[0]} attr=#{t[1]} dynamic_parent=#{t[2]} #{ex.tally.sort_by { -_2 }.first(3).inspect[0, 200]}"
end
