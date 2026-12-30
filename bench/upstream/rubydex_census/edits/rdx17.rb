# RDX17 review findings: visibility and singleton existence across an unrelated reopening. ruby rdx17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def add(g, f, s) = (g.index_source("file:///#{f}.rb", s, "ruby"); g.resolve)
g = Rubydex::Graph.new
vis = ["class Foo; def self.x; end; private_class_method :x; end", "def Foo.x; end", "class Foo; def work; end; end"].each_with_index.map { |s, i| add(g, "a#{i}", s); g["Foo::<Foo>#x()"]&.visibility }
puts "visibility of Foo.x after each file: #{vis.inspect} (Ruby: private, public, public)"
g = Rubydex::Graph.new; add(g, "a0", "class Foo; private_class_method :new; end"); a = g["Foo"].singleton_class&.name; add(g, "a1", "class Foo; def work; end; end")
puts "private_class_method :new: singleton #{a.inspect} then #{g["Foo"].singleton_class&.name.inspect}"
{ "Foo.new" => "class Foo; end\nFoo.new\n", "def self.x" => "class Foo; def self.x; end; end\n" }.each do |k, s|
  g = Rubydex::Graph.new; add(g, "m", "module Mixin; end"); add(g, "f", s); add(g, "r", "class Foo; extend Mixin; end")
  puts "example with #{k}: #{g["Foo"].singleton_class.ancestors.map(&:name).include?("Mixin")}"
end
