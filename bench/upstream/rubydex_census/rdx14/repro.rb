require "rubydex"
graph = Rubydex::Graph.new
graph.index_source("file:///thread.rbs", "class Thread\n  class Mutex\n  end\nend\nclass Mutex = Thread::Mutex\n", "rbs")
graph.index_source("file:///job.rb", "LOCK = Mutex.new\n", "ruby")
graph.resolve
p graph["Mutex"]&.references&.count
