# index_source + resolve per gem in forks on a debug build; reports crashes
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
seen = {}; dirs = Dir.children(ARGV[1]).group_by { _1[/\A(.+?)-\d/, 1] || _1 }.map { |_, v| v.max }.sort
dirs.each do |d|
  r, w = IO.pipe
  pid = fork { r.close; $stderr.reopen(w); g = Rubydex::Graph.new; g.index_all([File.join(ARGV[1], d)]); g.resolve; g.index_source("file:///zz.rb", "class Object; end\nmodule Kernel; end\n", "ruby"); g.resolve; exit!(0) }
  w.close; err = r.read; Process.wait(pid)
  puts "#{d}: #{$?.inspect[/pid.*/]} #{err.lines.grep(/panick|assert|error|Cannot/).first(3).join(' ').strip[0, 400]}" unless $?.success?; $stdout.flush
end
puts "scanned #{dirs.size} gems DONE"
