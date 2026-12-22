# ErrorHighlight.spot with a node from the prism gem, as Rails 7.2-8.1.4.1 call it.
require "error_highlight"
require "prism"
node = Prism.parse("foo.bar(1)\n").value.breadth_first_search { |n| n.type == :call_node && n.name == :bar }
begin
  p ErrorHighlight.spot(node)
rescue => e
  puts "#{e.class}: #{e.message}"
end
puts "ruby #{RUBY_VERSION} error_highlight #{ErrorHighlight::VERSION} prism gem #{Prism::VERSION} Ruby::Prism=#{defined?(Ruby::Prism).inspect}"
