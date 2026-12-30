# Does main already do the same once the extend was indexed from the start? ruby joint17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, init, *steps)
  g = Rubydex::Graph.new; init.each { |f, c| g.index_source("file:///#{f}.rb", c, "ruby") }; g.resolve
  steps.each { |f, c| c ? g.index_source("file:///#{f}.rb", c, "ruby") : g.delete_document("file:///#{f}.rb"); g.resolve }
  puts "#{label}: singleton=#{g["Foo"].singleton_class&.name.inspect} x=#{g["Foo::<Foo>#x()"]&.visibility.inspect}"
end
P = "module Foo; def self.x; end; private_class_method :x; end"; R = "def Foo.x; end"
go "extend Foo from the start, unrelated reopen", { "a" => P, "b" => "module Foo; extend Foo; end" }, ["r", R], ["c", "module Foo; def y; end; end"]
go "extend Mix from the start, Mix reopened", { "m" => "module Mix; end", "a" => P, "b" => "module Foo; extend Mix; end" }, ["r", R], ["c", "module Mix; def z; end; end"]
go "private_class_method :new, extend Foo from the start, removed", { "a" => "module Foo; private_class_method :new; end", "b" => "module Foo; extend Foo; end" }, ["b", nil]
go "extend self from the start, removed", { "a" => "module Foo; def self.x; end; end", "b" => "module Foo; extend self; end" }, ["b", nil]
