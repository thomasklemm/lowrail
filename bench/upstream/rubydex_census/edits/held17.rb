# Cases where e79f239746 is wrong and its parent right. ruby held17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, init, change, name)
  s = init.dup; g = Rubydex::Graph.new; s.each { |f, c| g.index_source("file:///#{f}.rb", c, "ruby") }; g.resolve
  change.each { |f, c| c ? (s[f] = c; g.index_source("file:///#{f}.rb", c, "ruby")) : (s.delete(f); g.delete_document("file:///#{f}.rb")) }; g.resolve
  f = Rubydex::Graph.new; s.each { |n, c| f.index_source("file:///#{n}.rb", c, "ruby") }; f.resolve
  show = ->(x) { [x[name]&.definitions&.count, x["Foo::<Foo>"]&.members&.map(&:name), x["Foo"]&.singleton_class&.name, x.diagnostics.count] }
  puts "#{label}: #{show.(g) == show.(f) ? "same" : "DIFF"} edited=#{show.(g)} fresh=#{show.(f)}"
end
go "1 alias singleton removed", { "aux" => "module M; end; ALIAS = Foo; class << ALIAS; def a; end; end", "foo" => "class Foo; extend M; class << self; def x; end; end; end" }, { "aux" => nil }, "Foo::<Foo>#x()"
go "2 superclass method removed", { "p" => "class Parent; def self.x; end; end", "foo" => "class Foo < Parent; private_class_method :x; end" }, { "p" => "class Parent; end" }, "Foo::<Foo>#x()"
go "3 mixin method and class body removed", { "a" => "module M; end; class Foo; extend M; private_class_method :x; end", "b" => "module M; def x; end; end; class Foo; def y; end; end" }, { "b" => nil }, "Foo::<Foo>#x()"
go "4 def Foo.x removed with the parent's file", { "aux" => "class Parent; end; def Foo.x; end", "foo" => "class Foo < Parent; end" }, { "aux" => nil }, "Foo::<Foo>#x()"
