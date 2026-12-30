# Editing a module two extends away must not change visibility. ruby transitive17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
g = Rubydex::Graph.new
v = [{ "m" => "module M; end", "a" => "module A; extend M; end; class Foo; extend A; def self.x; end; private_class_method :x; end" }, { "r" => "def Foo.x; end" }, { "m" => "module M; def y; end; end" }].map do |h|
  h.each { |f, s| g.index_source("file:///#{f}.rb", s, "ruby") }; g.resolve; g["Foo::<Foo>#x()"].visibility
end
puts "Foo.x: #{v.inspect} (Ruby: private, public, public)"
