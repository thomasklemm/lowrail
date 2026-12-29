$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
{ "superclass arg" => "class T; end\nclass C < DelegateClass(T); end", "superclass arg path" => "module M; class T; end; end\nclass C < DelegateClass(M::T); end",
  "superclass Struct.new(*T)" => "T = [:a]\nclass C < Struct.new(*T); end", "superclass Struct block" => "class T; end\nclass C < Struct.new(:a) { def x; T; end }; end",
  "superclass migration arg" => "class T; end\nmodule AR; end\nclass C < AR::Migration[T]; end", "superclass ternary" => "class T; end\nclass U; end\nclass C < (defined?(U) ? U : T); end",
  "superclass chain" => "class T; end\nclass C < T.build(1).new; end", "Class.new call arg" => "class T; end\nC = Class.new(DelegateClass(T))", "Class.new anon" => "class T; end\nfoo(Class.new(DelegateClass(T)))",
  "op-assign" => "class T; end\nclass C\n A ||= Class.new(T)\nend" }.each do |k, src|
  g = Rubydex::Graph.new; g.index_source("file:///a.rb", src, "ruby"); g.resolve
  puts "#{k}: T refs=#{(g["T"] || g["M::T"]).references.count}"
end
g = Rubydex::Graph.new; g.index_source("file:///a.rbs", "class Thread\nend\nclass Thread::Mutex\nend\nclass Mutex = Thread::Mutex\nmodule MM = Thread\n", "rbs"); g.index_source("file:///b.rb", "Mutex.new", "ruby"); g.resolve
puts "rbs alias: #{g["Mutex"].inspect[0,120]} diags=#{g.diagnostics.map(&:message)}"
