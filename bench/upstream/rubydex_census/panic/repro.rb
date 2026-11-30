require "rubydex"

graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", <<~RUBY, "ruby")
  module Foo
    A = 1
    A
    A
  end
RUBY
graph.resolve

graph.index_source("file:///reopen.rb", "module Foo; end\n", "ruby")
graph.resolve # panics: Cannot add the same exact reference to a declaration twice

puts "no crash"
