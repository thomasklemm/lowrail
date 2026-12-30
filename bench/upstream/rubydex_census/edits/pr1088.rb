# Hand-written forms of the crash with #1088. ruby pr1088.rb WORKTREE
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def try(label, *srcs)
  pid = fork { $stderr.reopen("/tmp/r1088.err", "w"); g = Rubydex::Graph.new; srcs.each_with_index { |s, i| g.index_source("file:///#{i}.rb", s, "ruby") }; g.resolve; exit!(0) }
  Process.wait(pid); puts "#{label}: #{$?.success? ? "ok" : "CRASH #{File.read("/tmp/r1088.err")[/panicked at (\S+)/, 1]}"}"
end
A = "class Foo::Bar; end\n"
try "A child, call, class << self", A, "class Foo::Bar::Baz < Foo::Bar\n  I18n.t\n  class << self; end\nend\n"
try "A without class << self", A, "class Foo::Bar::Baz < Foo::Bar\n  I18n.t\nend\n"
try "A without call", A, "class Foo::Bar::Baz < Foo::Bar\n  class << self; end\nend\n"
try "A def self", A, "class Foo::Bar::Baz < Foo::Bar\n  I18n.t\n  def self.x; end\nend\n"
try "A one file", A + "class Foo::Bar::Baz < Foo::Bar\n  I18n.t\n  class << self; end\nend\n"
try "A no superclass", A, "class Foo::Bar::Baz\n  I18n.t\n  class << self; end\nend\n"
M = "class Foo::Bar::Baz < Foo::Bar\n  include Mixin\n  Foo::Qux.to_json\n  Foo::Worker.perform\nend\n"
try "B include and two calls", A, M
try "B one call", A, M.sub(/^  Foo::Q.*\n/, "")
try "B no include", A, M.sub(/^  include.*\n/, "")
try "B one file", A + M
