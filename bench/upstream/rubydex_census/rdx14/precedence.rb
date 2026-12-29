require "rubydex"
def add(g, f, s) = g.index_source("file:///#{f}", s, f.end_with?(".rbs") ? "rbs" : "ruby")
def graph(h) = Rubydex::Graph.new.tap { |g| h.each { |f, s| add(g, f, s) }; g.resolve }
def anc(g, n) = g[n]&.then { |d| d.respond_to?(:ancestors) ? d.ancestors.map(&:name)[1] : d.class.name }
BASE = "class Base\nend\n"
CASES = {
 "override class Lock (fresh)" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end", "z.rb" => "class Lock; def x; end; end" }, nil, "Child"],
 "override Lock = Custom (fresh)" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end", "z.rb" => "class Custom; end; Lock = Custom" }, nil, "Child"],
 "override Lock = Middle = Custom (fresh)" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end", "z.rb" => "class Custom; end; Middle = Custom; Lock = Middle" }, nil, "Child"],
 "override Object::Lock (fresh)" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end", "z.rb" => "class Object::Lock; end" }, nil, "Child"],
 "add class Lock later" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end" }, ["z.rb", "class Lock; def x; end; end"], "Child"],
 "add Lock = Custom later" => [{ "a.rbs" => BASE + "class Lock = Base", "use.rb" => "class Child < Lock; end" }, ["z.rb", "class Custom; end; Lock = Custom"], "Child"],
 "1a extend, unrelated D" => [{ "a.rbs" => "module RealM\nend\nmodule M = RealM", "use.rb" => "class C; extend M; end; class D; extend RealM; end" }, ["z.rb", "module CustomM; end; M = CustomM"], "D::<D>"],
 "1d missing target" => [{ "a.rbs" => "class Lock = Missing", "use.rb" => "class Child < Lock; end" }, ["z.rb", "class Lock; end"], "Child"],
 "2a ::Thread::Lock" => [{ "a.rbs" => "module Thread\n  class Mutex\n  end\n  class Lock = Mutex\nend", "use.rb" => "module Thread; class Child < Lock; end; end" }, ["z.rb", "class ::Thread::Lock; def x; end; end"], "Thread::Child"],
 "2c private_constant" => [{ "a.rbs" => BASE + "module Foo\n  class Lock = Base\nend", "b.rb" => "module Foo; private_constant :Lock; end", "use.rb" => "class Child < Foo::Lock; end" }, ["z.rb", "class ::Foo::Lock; def x; end; end"], "Child"],
}
CASES.each { |k, (h, e, n)| g = graph(h); (add(g, *e); g.resolve) if e; puts "#{k.ljust(42)} #{anc(g, n).inspect.ljust(18)} x on #{g.declarations.map(&:name).grep(/#x\(/)}#{" fresh=#{anc(graph(h.merge([e].to_h)), n).inspect}" if e}" }
g = graph("a.rbs" => BASE + "class Lock = Base", "sub.rb" => "class Lock::Sub; end", "z.rb" => "class Object::Lock; end"); puts "3 Lock::Sub (fresh)".ljust(43) + g.declarations.map(&:name).grep(/Sub$/).inspect
