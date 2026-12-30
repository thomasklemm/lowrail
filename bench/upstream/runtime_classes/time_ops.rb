# frozen_string_literal: true

# One arm of a paired timing (time_ab.rb starts it): boots a census app with gems or patches swapped in, warms every
# workload, then runs the workload the driver names on the socket and answers with its wall and CPU nanoseconds.
#   ruby [--yjit|--zjit] time_ops.rb APP SOCKET WARMUP [GEM=/checkout/lib | /absolute/patch.rb]...
# A GEM=lib arm puts a checkout ahead of the bundled gem before the app boots; a patch loads after boot.
require_relative "../census/harness"
require "socket"

name, path, warmup, *arms = ARGV
libs, patches = arms.partition { _1.include?("=") }
libs = libs.to_h { _1.split("=", 2) }
libs.each_value { $LOAD_PATH.unshift(_1) }
RailsCensus.boot(name)
patches.each { require _1 }
ops = RailsCensus.workloads(name)
libs.each do |gem, lib|
  loaded = $LOADED_FEATURES.grep(%r{/lib/#{gem}\.rb\z})
  raise "#{gem} came from #{loaded}" unless loaded == [File.join(lib, "#{gem}.rb")]
end
run = lambda do |op|
  call = op.call
  wall = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
  cpu = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID, :nanosecond)
  call.call
  cpu = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID, :nanosecond) - cpu
  wall = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - wall
  RailsCensus.reset_side_effects
  "#{wall} #{cpu}"
end
Integer(warmup).times { ops.each(&run) }
GC.start
driver = UNIXSocket.new(path)
driver.puts JSON.generate(ruby: RUBY_DESCRIPTION, rails: RailsCensus.rails_sha, workloads: ops.map(&:name))
while (line = driver.gets&.chomp)
  answer = if line == "jit"
    stats = case RailsCensus.mode
    when "yjit" then RubyVM::YJIT.runtime_stats
    when "zjit" then RubyVM::ZJIT.stats
    else {}
    end
    JSON.generate(stats.select { |k, v| v.is_a?(Integer) && k.match?(/invalid|compiled|code_region/) && !k.match?(/time/) })
  else
    run.call(ops.fetch(Integer(line)))
  end
  driver.puts answer
end
