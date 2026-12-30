# RDX17 review cases: singletons that descend from the reopened namespace. ruby descendants17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, *steps)
  g = Rubydex::Graph.new; s = {}
  show = ->(x) { [x["Foo"]&.singleton_class&.name, x["Foo::<Foo>#x()"]&.visibility] }
  steps.each { |f, c| c ? (s[f] = c; g.index_source("file:///#{f}.rb", c, "ruby")) : (s.delete(f); g.delete_document("file:///#{f}.rb")); g.resolve }
  f = Rubydex::Graph.new; s.each { |n, c| f.index_source("file:///#{n}.rb", c, "ruby") }; f.resolve
  puts "#{label}: edited=#{show.(g)} fresh=#{show.(f)}"
end
P = "module Foo; def self.x; end; private_class_method :x; end"
go "extend self removed", ["a", "module Foo; def self.x; end; end"], ["b", "module Foo; extend self; end"], ["b", nil]
go "extend Foo, unrelated reopen", ["a", P], ["r", "def Foo.x; end"], ["b", "module Foo; extend Foo; end"], ["c", "module Foo; def y; end; end"]
go "extend Mix, Mix reopened", ["m", "module Mix; end"], ["a", P], ["r", "def Foo.x; end"], ["b", "module Foo; extend Mix; end"], ["c", "module Mix; def z; end; end"]
go "extend Mix from the start, Mix reopened", ["m", "module Mix; end"], ["a", P.sub(";", "; extend Mix;")], ["r", "def Foo.x; end"], ["c", "module Mix; def z; end; end"]
go "private_class_method :new, extend Foo removed", ["a", "module Foo; private_class_method :new; end"], ["b", "module Foo; extend Foo; end"], ["b", nil]
