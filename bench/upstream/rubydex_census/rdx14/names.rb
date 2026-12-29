require "prism"
N = %w[Mutex Queue SizedQueue ConditionVariable YAML]
class V < Prism::Visitor
  attr_reader :hits
  def initialize = (@hits = []; @depth = 0; super())
  def nest(n, name) = ((@hits << [n.location.start_line, n.slice.lines.first.strip[0, 80]] if @depth == 0 && N.include?(name.delete_prefix("::").delete_prefix("Object::"))); @depth += 1; yield; @depth -= 1)
  def visit_class_node(n) = nest(n, n.constant_path.slice) { super }
  def visit_module_node(n) = nest(n, n.constant_path.slice) { super }
  %i[constant_write constant_or_write].each { |k| define_method("visit_#{k}_node") { |n| @hits << [n.location.start_line, n.slice.lines.first.strip[0, 80]] if @depth == 0 && N.include?(n.name.to_s); super(n) } }
end
ARGV.each do |root|
  files = Dir.glob("#{root}/**/*.rb").select { File.file?(_1) }; n = 0
  files.each { |f| s = File.binread(f); next unless s.match?(/Mutex|Queue|ConditionVariable|YAML/); v = V.new; v.visit(Prism.parse(s).value); v.hits.each { |l, t| n += 1; puts "#{f.delete_prefix(root)}:#{l} #{t}" } rescue nil }
  puts "#{root}: #{files.size} files, #{n} top-level definitions"
end
