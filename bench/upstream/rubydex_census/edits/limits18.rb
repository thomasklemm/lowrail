# Stale mixin after its extend is deleted, with and without editing the mixin first; duplicate descendants. ruby limits18.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
S = { "m" => "module M; def x; end; end", "n" => "module N; def y; end; end", "a" => "class Foo; extend N; end", "b" => "class Foo; extend M; end" }
E1 = ["m", "module M; def changed; end; end"]
def go(label, init, *steps)
  g = Rubydex::Graph.new; s = init.dup; init.each { |f, c| g.index_source("file:///#{f}.rb", c, "ruby") }; g.resolve
  steps.each { |f, c| c ? (s[f] = c; g.index_source("file:///#{f}.rb", c, "ruby")) : (s.delete(f); g.delete_document("file:///#{f}.rb")); g.resolve }
  f = Rubydex::Graph.new; s.each { |n, c| f.index_source("file:///#{n}.rb", c, "ruby") }; f.resolve
  show = ->(x) { [x["Foo"]&.singleton_class&.ancestors&.map(&:name)&.first(3), x["M"].descendants.map(&:name).sort] }
  puts "#{label}: edited=#{show.(g)} fresh=#{show.(f)}"
end
go "extend M deleted, M never edited", S, ["b", nil]
go "M edited, then extend M deleted", S, E1, ["b", nil]
go "N edited, then extend M deleted", S, ["n", "module N; def z; end; end"], ["b", nil]
go "alias A=Foo added, then M edited", S, ["al", "A = Foo; class << A; def q; end; end"], E1
go "alias added, M never edited", S, ["al", "A = Foo; class << A; def q; end; end"]
