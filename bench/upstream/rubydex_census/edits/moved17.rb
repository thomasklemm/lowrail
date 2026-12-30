# Singleton body behind an alias that moves. ruby moved17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, body, change)
  s = { "k" => "module Foo; class K; end; end; module Bar; class K; end; end", "alias" => "A = Foo", "body" => body }
  show = ->(g) { %w[Foo::K Bar::K Foo Bar].map { |n| g[n]&.singleton_class&.members&.map(&:name) } }
  g = Rubydex::Graph.new; s.each { |f, c| g.index_source("file:///#{f}.rb", c, "ruby") }; g.resolve
  if change then g.index_source("file:///alias.rb", change, "ruby"); s["alias"] = change else g.delete_document("file:///alias.rb"); s.delete("alias") end; g.resolve
  f = Rubydex::Graph.new; s.each { |n, c| f.index_source("file:///#{n}.rb", c, "ruby") }; f.resolve
  puts "#{label}: #{show.(g) == show.(f) ? "same" : "DIFF edited=#{show.(g)} fresh=#{show.(f)}"}"
end
K = "class A::K; class << self; def x; end; end; end"
go "class A::K body, alias moves", K, "A = Bar"
go "class A::K body, alias deleted", K, nil
go "class << A, alias moves", "class << A; def x; end; end", "A = Bar"
go "class << A, alias deleted", "class << A; def x; end; end", nil
go "def A.x, alias moves", "def A.x; end", "A = Bar"
