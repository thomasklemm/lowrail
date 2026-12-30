# A mixin that is edited must not cost the extending class its singleton. ruby livemixin17.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def go(label, first, *steps)
  s = first.dup; g = Rubydex::Graph.new; s.each { |f, c| g.index_source("file:///#{f}.rb", c, "ruby") }; g.resolve
  show = ->(x) { [x["Foo"].singleton_class&.ancestors&.map(&:name)&.first(3), x["N"]&.descendants&.map(&:name)&.sort] }
  out = steps.map { |f, c| s[f] = c; g.index_source("file:///#{f}.rb", c, "ruby"); g.resolve; show.(g) }
  f = Rubydex::Graph.new; s.each { |n, c| f.index_source("file:///#{n}.rb", c, "ruby") }; f.resolve
  puts "#{label}: #{out.last == show.(f) ? "same" : "DIFF"} edited=#{out.last} fresh=#{show.(f)}"
end
M = "module N; def y; end; end; module M; end"
go "steps", { "m" => M }, ["a", "class Foo; extend N; end"], ["b", "class Foo; extend M; end"], ["c", "module M; def z; end; end"]
go "joint, mixin reopened", { "m" => M, "a" => "class Foo; extend N; end" }, ["c", "module N; def z; end; end"]
go "joint, mixin file edited", { "m" => M, "a" => "class Foo; extend N; end" }, ["m", M.sub("def y", "def z")]
