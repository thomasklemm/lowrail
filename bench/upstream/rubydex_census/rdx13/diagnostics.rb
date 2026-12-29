$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
["foo::Gone.new", "foo::Bar::Baz.new", "foo::Bar::Baz.other", "A = foo::Gone", "A = foo::Bar::Baz", "p foo::Bar::Baz",
 "foo.private_constant :X", "foo::Gone.private_constant :X", "foo::Bar::Baz.private_constant :X", "Real.private_constant :X",
 "foo.private_constant(:X) { Known }", "foo::Gone.private_constant(:X) { Known }", "foo::Bar::Baz.private_constant(:X) { Known }", "Real.private_constant(:X) { Known }",
 "foo::Gone.private_constant(*list)", "foo::Bar::Baz.private_constant(*list)",
 "foo::Bar, X9 = 1, 2", "foo::Bar::Baz, X9 = 1, 2", "class K < foo::S::A = Known; end", "class K < foo::A = Known; end"].each do |s|
  g = Rubydex::Graph.new
  g.index_source("file:///k.rb", "class Known; end\nclass Real; X = 1; end\n", "ruby")
  g.index_source("file:///a.rb", "class Host\nX = 1\n#{s}\nend\n", "ruby"); g.resolve
  d = g.diagnostics.map { l = _1.location.to_display; "#{_1.rule.to_s.split("::").last}@#{l.start_column}" }.reject { _1.start_with?("ParseWarning") }
  puts "#{s.ljust(52)} #{d.tally} known=#{g["Known"].references.count}"
end
