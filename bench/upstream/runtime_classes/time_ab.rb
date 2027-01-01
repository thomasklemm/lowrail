# frozen_string_literal: true

# Paired whole-operation timing: two base and two patched processes of one census app, warmed, then pinned to one core
# and asked for one operation at a time in a shuffled order, so host drift hits every arm alike.
#   ruby time_ab.rb OUT.json APP MODE [BASE_ARM...] -- PATCHED_ARM...   MODE: interp, yjit or zjit; arms: time_ops.rb
#   ruby time_ab.rb --report OUT.json... [--workloads]
# Report: per workload the median over rounds of patched/base (geometric mean of the two processes of each arm), and
# the mix, the geometric mean over workloads, with a bootstrap interval over rounds. A/A is the same for base 2/base 1.
require "fileutils"
require "json"
require "socket"
require "tmpdir"

# Each process gets its own copy of the app's data: a workload's setup deletes the rows of the one before it.
# PostgreSQL and Redis copies are renamed in the environment (Redis: a server on 6390 with 128 databases, seeded from
# the census one), SQLite apps run in their own copy of the directory.
def isolate(exports, app, copy)
  own = "census-t#{copy}"
  dir = exports[/^cd (.*)$/, 1]
  databases = exports.scan(/census_[a-z_]+/).uniq
  databases.each do |db|
    system("dropdb", "--if-exists", "#{db}_t#{copy}", err: File::NULL)
    system("createdb", "-T", db, "#{db}_t#{copy}", exception: true)
  end
  exports = exports.gsub(/census_[a-z_]+/) { "#{_1}_t#{copy}" }
  redis = lambda do |db|
    to = Integer(db) + 16 * (copy + 1)
    script = "for _, k in ipairs(redis.call('keys', '*')) do redis.call('copy', k, k, 'DB', ARGV[1], 'REPLACE') end"
    system("redis-cli", "-p", "6390", "-n", to.to_s, "flushdb", out: File::NULL, exception: true)
    system("redis-cli", "-p", "6390", "-n", db, "eval", script, "0", to.to_s, out: File::NULL, exception: true)
    to
  end
  exports = exports.gsub(%r{localhost:6379/(\d+)}) { "localhost:6390/#{redis.($1)}" }
  exports = exports.gsub(/DISCOURSE_REDIS_DB=(\d+)/) { "DISCOURSE_REDIS_DB=#{redis.($1)}\nexport DISCOURSE_REDIS_PORT=6390" }
  return exports if databases.any?
  # Campfire and Writebook cache fragments in the default Redis database: shared, the copies would overwrite each other.
  exports += "export REDIS_URL=redis://localhost:6390/#{redis.("0")}\n"
  target = File.join(File.dirname(dir), "#{own}-#{app}")
  FileUtils.rm_rf(target)
  system("cp", "-a", dir, target, exception: true)
  exports.gsub(dir, target)
end

def median(list) = list.sort.then { |s| (s[(s.size - 1) / 2] + s[s.size / 2]) / 2.0 }

def report(path, workloads)
  run = JSON.parse(File.read(path))
  times = run["times"]
  names = run["workloads"]
  pct = ->(log) { format("%+.1f%%", (Math.exp(log) - 1) * 100) }
  %w[wall cpu].each_with_index do |clock, k|
    logs = names.each_index.map { |w| times.map { |round| round[w].map { Math.log(_1[k]) } } }
    change = logs.map { |rounds| rounds.map { |b1, b2, p1, p2| (p1 + p2 - b1 - b2) / 2 } }
    aa = logs.map { |rounds| rounds.map { |b1, b2, *| b2 - b1 } }
    bb = logs.map { |rounds| rounds.map { |_, _, p1, p2| p2 - p1 } }
    mix = ->(sets, pick) { sets.sum { |rounds| median(pick.map { rounds[_1] }) } / sets.size }
    rng = Random.new(1)
    interval = lambda do |sets|
      draws = Array.new(500) { mix.(sets, Array.new(times.size) { rng.rand(times.size) }) }.sort
      "#{pct.(mix.(sets, [*0...times.size]))} [#{pct.(draws[12])}, #{pct.(draws[487])}]"
    end
    puts "#{File.basename(path, ".json")}\t#{clock}\tmix #{interval.(change)}\tA/A #{interval.(aa)}\tB/B #{interval.(bb)}"
    next unless workloads && clock == "wall"
    names.each_index.sort_by { median(change[_1]) }.each do |w|
      ms = [0, 2].map { |i| median(times.flat_map { |round| round[w][i, 2].map(&:first) }) / 1e6 }
      puts format("    %-46s %7.2f -> %7.2f ms  %-26s A/A %s", names[w][0, 46], *ms, interval.([change[w]]), interval.([aa[w]]))
    end
  end
  return unless workloads
  compiled = run["jit"].map do |before, after|
    after.filter_map { |k, v| "#{k} +#{v - before.fetch(k, 0)}" if v != before.fetch(k, 0) && k.match?(/compiled_iseq|invalidation_count/) }.join(", ")
  end
  puts "    compiled while measuring: #{compiled.join(" | ")}"
end

if ARGV.delete("--report")
  detail = ARGV.delete("--workloads")
  ARGV.each { report(_1, detail) }
  exit
end

out, app, mode, *arms = ARGV
raise "fresh output required" if File.exist?(out)
split = arms.index("--")
base, patched = arms[...split], arms[split + 1..]
warmup = ENV.fetch("TIME_WARMUP", mode == "interp" ? "30" : "200")
rounds = Integer(ENV.fetch("TIME_ROUNDS", "60"))
core = ENV.fetch("CPUS", "2")
prefix = ENV.fetch("TD1_RUBY", "#{Dir.home}/.local/share/mise/installs/ruby/4.1.0")
exports = IO.popen([{ "TD1_CORPUS" => ENV.fetch("TD1_CORPUS", "census"), "TD1_RUBY" => prefix }, "ruby", File.join(__dir__, "../td1/env.rb"), app], &:read)
command = { "interp" => "ruby", "yjit" => "ruby --yjit", "zjit" => "ruby --zjit" }.fetch(mode)
Dir.mktmpdir do |dir|
  workers = [base, base, patched, patched].each_with_index.map do |arm, i|
    path = File.join(dir, i.to_s)
    server = UNIXServer.new(path)
    script = "#{isolate(exports, app, i)}\nexport CENSUS_MODE=#{mode == "interp" ? "interpreter" : mode}\nexec bundle exec #{command} \"$@\""
    pid = spawn("bash", "-c", script, "worker", File.join(__dir__, "time_ops.rb"), app, path, warmup, *arm,
      %i[out err] => ["#{out}.#{i}.log", "w"])
    # One warms at a time: parallel arms would change the same rows at once.
    until server.wait_readable(0.5)
      raise "worker #{i} died, see #{out}.#{i}.log" if Process.wait(pid, Process::WNOHANG)
    end
    socket = server.accept
    [pid, socket, JSON.parse(socket.gets)]
  end
  workers.each { |pid,| system("taskset", "-acp", core, pid.to_s, out: File::NULL, exception: true) }
  ask = lambda do |i, line|
    workers[i][1].puts(line)
    workers[i][1].gets or raise "worker #{i} died, see #{out}.#{i}.log"
  end
  names = workers.first.last["workloads"]
  raise "arms have different workloads" unless workers.all? { _1.last == workers.first.last }
  jit = workers.each_index.map { |i| [JSON.parse(ask.(i, "jit"))] }
  rng = Random.new(1)
  times = Array.new(rounds) do
    round = Array.new(names.size) { Array.new(4) }
    [*0...names.size].shuffle(random: rng).each do |w|
      [0, 1, 2, 3].shuffle(random: rng).each { |i| round[w][i] = ask.(i, w).split.map(&:to_i) }
    end
    round
  end
  workers.each_index { |i| jit[i] << JSON.parse(ask.(i, "jit")) }
  workers.each { |pid, socket,| socket.close; Process.wait(pid) }
  File.write(out, JSON.generate(app:, mode:, ruby: workers[0][2]["ruby"], rails: workers[0][2]["rails"], base:, patched:, warmup:, rounds:,
    cpu: File.read("/proc/cpuinfo")[/^model name\s*: (.*)/, 1], workloads: names, jit:, times:).gsub(Dir.home, "~"))
end
report(out, true)
