$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
T = "class Thread\n  class Mutex\n    def lock: () -> void\n  end\nend\n"
RE = "class Mutex; def x; end; K = 2; end\n"
{ "rbs alias" => [T + "class Mutex = Thread::Mutex\n", "rbs"], "ruby alias" => ["class Thread; class Mutex; def lock; end; end; end\nMutex = Thread::Mutex\n", "ruby"] }.each do |kind, (src, lang)|
  %w[a z].each do |f|
    g = Rubydex::Graph.new
    g.index_source("file:///#{f}.#{lang == "rbs" ? "rbs" : "rb"}", src, lang); g.index_source("file:///m.rb", RE, "ruby"); g.resolve
    puts "#{kind}, alias file #{f == "a" ? "first" : "last"}: #{g["Mutex"].class} #{g.declarations.map(&:name).grep(/x\(|K$/).sort}"
  end
end
