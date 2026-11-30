# Usage: ruby -I RUBYDEX/lib order.rb ALIAS_URI
require "rubydex"
g = Rubydex::Graph.new
g.index_source(ARGV[0], "Foo = LegacyFoo unless defined?(Foo)\n", "ruby")
g.index_source("file:///lib/foo.rb", "module Foo\n  module Bar; end\nend\nLegacyFoo = Foo\n", "ruby")
g.index_source("file:///lib/object.rb", "class Object\n  include Foo::Bar\nend\n", "ruby")
g.resolve
puts "#{ARGV[0]}: Foo is #{g["Foo"].class.name}, Foo::Bar #{g["Foo::Bar"] ? "declared" : "missing"}, Object includes Foo::Bar: #{g["Object"].ancestors.map(&:name).include?("Foo::Bar")}"
