# Runs the RDX17 body example: ruby body17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
b = binding; b.eval(File.read(File.join(__dir__, "../../pr-queue/items/RDX17.md"))[/```ruby\n(.*?)```/m, 1].lines[0..-2].join)
names = -> { b.local_variable_get(:graph)["Foo"].singleton_class.ancestors.map(&:name) }
puts "after reopening: #{names.call.include?("Mixin")}"
g = b.local_variable_get(:graph); g.delete_document("file:///reopen.rb"); g.resolve
puts "after removing it again: #{names.call.include?("Mixin")}"
[["extend", "class Foo; extend Mixin; end\n", "Mixin"], ["superclass", "class Foo < Parent; end\n", "Parent::<Parent>"]].each do |label, src, name|
  [true, false].each do |called|
    g = Rubydex::Graph.new
    { "mixin" => "module Mixin; end; class Parent; end\n", "foo" => "class Foo; end\n#{"Foo.new\n" if called}", "reopen" => src }.each { |f, s| g.index_source("file:///#{f}.rb", s, "ruby") }; g.resolve
    has = -> { g["Foo"].singleton_class&.ancestors&.map(&:name)&.include?(name) }
    before = has.call; g.delete_document("file:///reopen.rb"); g.resolve
    puts "#{label}, called=#{called}: indexed together #{before.inspect}, after removing the reopening file #{has.call.inspect}"
  end
end
