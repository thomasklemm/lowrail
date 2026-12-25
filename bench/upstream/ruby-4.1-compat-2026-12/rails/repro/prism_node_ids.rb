# Node ids differ by prism version: which node the bundle's prism gem finds for the id Ruby reports. usage: ruby [-rbundler/setup] prism_node_ids.rb
require "prism"
src = "x = nil\nx.upcase\n"
def m(src) = eval(src, binding, "t.rb", 1)
begin; m(src); rescue => e; end
loc = e.backtrace_locations.first
id = RubyVM::AbstractSyntaxTree.node_id_for_backtrace_location(loc)
found = Prism.parse(src).value.breadth_first_search { |n| n.node_id == id }
puts "ruby=#{RUBY_VERSION} prism gem=#{Prism::VERSION} node_id=#{id} found=#{found&.type.inspect} slice=#{found&.slice.inspect}"
p(found && ErrorHighlight.spot(found))
