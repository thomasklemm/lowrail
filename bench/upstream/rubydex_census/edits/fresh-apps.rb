# Index each app once, resolve once; report aborts. ruby fresh-apps.rb WORKTREE APP...
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
ARGV[1..].each do |app|
  pid = fork { $stderr.reopen("/tmp/fresh-apps.err", "w"); g = Rubydex::Graph.new; Dir.glob("#{app}/**/*.{rb,rake}").sort.each { |f| s = File.read(f); g.index_source("file://#{f}", s, "ruby") if s.valid_encoding? }; g.resolve; exit!(0) }
  Process.wait(pid); puts "#{File.basename(app)} #{$?.success? ? "ok" : "CRASH #{File.read("/tmp/fresh-apps.err")[/panicked at (\S+)/, 1]}"}"; $stdout.flush
end
