require "rubydex"
["A = Known", "A = Known and C1", "A = Known or C1", "A = Known && C1", "(A = Known) and C1", "A = foo(Known) and C1", "A = 1 and C1", "Known::A = 1 and C1", "foo::Bar::Baz = 1 and C1", "a = Known and C1"].each do |src|
  g = Rubydex::Graph.new
  g.index_source("file:///k.rb", "class Known; end\nclass C1; end\n", "ruby")
  g.index_source("file:///a.rb", src + "\n", "ruby")
  g.resolve
  refs = g.constant_references.select { |r| r.location.uri.end_with?("a.rb") }.map { |r| (r.is_a?(Rubydex::ResolvedConstantReference) ? r.declaration.name : "?#{r.name}") + "@#{r.location.to_display.start_column}" }
  puts "#{src.ljust(26)} A=#{(g["A"] || g["Known::A"])&.class.inspect} refs=#{refs.sort} diags=#{g.diagnostics.map { _1.rule.to_s }}"
end
