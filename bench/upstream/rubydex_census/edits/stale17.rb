# Astra's cases on 88e8aa233b: members that must go with the singleton. ruby stale17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, a, b, name)
  g, f = Array.new(2) { Rubydex::Graph.new }
  g.index_source("file:///a.rb", a, "ruby"); g.index_source("file:///b.rb", b, "ruby"); g.resolve; g.delete_document("file:///b.rb"); g.resolve
  f.index_source("file:///a.rb", a, "ruby"); f.resolve
  show = ->(x) { [x[name]&.definitions&.count, x.diagnostics.map { _1.rule.to_s }.tally] }
  puts "#{label}: edited=#{show.(g)} fresh=#{show.(f)}"
end
go "ivar", "module Foo; extend self; end", "module Foo; @foo=2; end", 'Foo::<Foo>#@foo'
go "visibility target", "module M; end; class Foo; extend M; private_class_method :x; end", "module M; def x; end; end", "Foo::<Foo>#x()"
go "ivar, no extend", "module Foo; def self.y; end; end", "module Foo; @foo=2; end", 'Foo::<Foo>#@foo'
