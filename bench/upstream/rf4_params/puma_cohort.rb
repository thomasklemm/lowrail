# frozen_string_literal: true

# Request wall-time cohort under Puma: per round, fresh server processes for base, each candidate and base again
# (rotating order), each pinned to one core, with a keep-alive client pinned to another. Each process warms up
# (under a JIT until three 200-request windows in a row compile nothing), then times --windows windows of
# --requests requests, GC off per window (puma_server.rb's control paths). A process's value is its
# 10th-percentile window: client wall time per request, and server process CPU time per request. Change and A/A
# as in script/upstream-bench --wall: median of the ratios candidate/base and candidate/base2 per round, A/A the
# median of base2/base, 95% percentile-bootstrap intervals over rounds (seeded).
#   ruby puma_cohort.rb --out DIR --ruby PATH [--flags "--zjit"] --app DIR --variants rails,rails-pfmemo,... \
#     [--rounds 20] [--windows 30] [--requests 400] [--paths /items/42,/items/42?page=2&per_page=20]
require "json"
require "optparse"
require "socket"
require "fileutils"

opt = { rounds: 20, windows: 30, requests: 400, flags: "", server_core: 2, client_core: 4, warm: 4000,
        paths: "/items/42,/items/42?page=2&per_page=20" }
OptionParser.new do |o|
  %i[out ruby flags app variants paths].each { |k| o.on("--#{k} V") { opt[k] = _1 } }
  %i[rounds windows requests server_core client_core warm].each { |k| o.on("--#{k.to_s.tr('_', '-')} N", Integer) { opt[k] = _1 } }
end.parse!
out = opt.fetch(:out)
raise "#{out} exists" if File.exist?(out)
FileUtils.mkdir_p(File.join(out, "raw"))
app = File.expand_path(opt.fetch(:app))
variants = opt.fetch(:variants).split(",")
base = variants.first
labels = ["#{base}", *variants.drop(1), "#{base}#2"]
paths = opt[:paths].split(",")
File.write(File.join(out, "options.json"), JSON.pretty_generate(opt.merge(labels: labels, argv: ARGV)))

class Client
  def initialize(port) = (@s = TCPSocket.new("127.0.0.1", port); @s.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1); @buf = +"".b)

  def get(path)
    @s.write("GET #{path} HTTP/1.1\r\nHost: localhost\r\nAccept: */*\r\nUser-Agent: k6/0.50\r\n\r\n")
    @buf << @s.readpartial(65_536) until (i = @buf.index("\r\n\r\n"))
    head = @buf.slice!(0, i + 4)
    raise "bad response: #{head}" unless head.start_with?("HTTP/1.1 200")
    if (len = head[/^content-length: *(\d+)/i, 1])
      @buf << @s.readpartial(65_536) while @buf.bytesize < len.to_i
      @buf.slice!(0, len.to_i)
    else
      body = +"".b
      loop do
        @buf << @s.readpartial(65_536) until (j = @buf.index("\r\n"))
        n = @buf.slice!(0, j + 2).to_i(16)
        @buf << @s.readpartial(65_536) while @buf.bytesize < n + 2
        body << @buf.slice!(0, n + 2)[0, n]
        break if n.zero?
      end
      body
    end
  end
end

def window(client, paths, n)
  client.get("/__begin")
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  n.times { |i| client.get(paths[i % paths.size]) }
  t = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
  JSON.parse(client.get("/__end")).merge("wall" => t / n)
end

def run_process(opt, app, variant, label, round, out, paths)
  stem = File.join(out, "raw", format("r%02d-%s", round, label.tr("#", "_")))
  port_file = "#{stem}.port"
  env = { "RF4_APP" => app, "BUNDLE_GEMFILE" => File.join(app, "Gemfile.#{variant}"), "RF4_PORT_FILE" => port_file,
          "PATH" => "#{File.dirname(opt[:ruby])}:#{ENV['PATH']}", "RUBYOPT" => nil,
          "RUBY_GC_HEAP_0_INIT_SLOTS" => "1000000", "RUBY_GC_HEAP_1_INIT_SLOTS" => "250000",
          "RUBY_GC_HEAP_2_INIT_SLOTS" => "100000", "RUBY_GC_HEAP_3_INIT_SLOTS" => "20000",
          "RUBY_GC_HEAP_4_INIT_SLOTS" => "10000" }
  cmd = ["taskset", "-c", opt[:server_core].to_s, opt[:ruby], *opt[:flags].split, "-rbundler/setup",
         File.join(__dir__, "puma_server.rb")]
  pid = Process.spawn(env, *cmd, out: "#{stem}.server.log", err: [:child, :out])
  600.times { break if File.size?(port_file); sleep 0.1 }
  info = JSON.parse(File.read(port_file))
  client = Client.new(info.fetch("port"))
  bodies = paths.to_h { |p| [p, client.get(p)] }
  opt[:warm].times { |i| client.get(paths[i % paths.size]) }
  # The control paths run once per window; past a JIT's call threshold they compiled inside timed windows.
  100.times { client.get("/__begin"); client.get("/__end") }
  warm = []
  if opt[:flags].match?(/jit/)
    flat = 0
    until flat == 3
      w = window(client, paths, 200)
      warm << w
      flat = w["jit_moved"].zero? ? flat + 1 : 0
      raise "#{label}: JIT never flat" if warm.size > 200
    end
  end
  windows = Array.new(opt[:windows]) { window(client, paths, opt[:requests]) }
  Process.kill("TERM", pid)
  Process.wait(pid)
  rec = { "label" => label, "variant" => variant, "round" => round, "info" => info, "bodies" => bodies,
          "warm_windows" => warm.size, "windows" => windows }
  File.write("#{stem}.json", JSON.generate(rec))
  rec
end

def p10(xs) = xs.sort[(xs.size - 1) / 10]
def median(xs) = (s = xs.sort; s.size.odd? ? s[s.size / 2] : (s[s.size / 2 - 1] + s[s.size / 2]) / 2.0)

# Pin this client process.
system("taskset", "-cp", opt[:client_core].to_s, Process.pid.to_s, out: File::NULL) or raise "taskset"
results = []
opt[:rounds].times do |r|
  order = labels.rotate(r % labels.size)
  order.each do |label|
    variant = label.delete_suffix("#2")
    rec = run_process(opt, app, variant, label, r, out, paths)
    jit_bad = rec["windows"].count { _1["jit_moved"] && !_1["jit_moved"].zero? }
    gc_bad = rec["windows"].count { _1["gc"] != 0 }
    results << { round: r, label: label, wall: p10(rec["windows"].map { _1["wall"] }),
                 cpu: p10(rec["windows"].map { _1["cpu"] / opt[:requests] }), jit_bad: jit_bad, gc_bad: gc_bad,
                 bodies: rec["bodies"].transform_values(&:hash) }
    $stderr.puts format("round %2d %-16s wall %.1f us cpu %.1f us jit_bad %d gc_bad %d", r, label,
      results.last[:wall] * 1e6, results.last[:cpu] * 1e6, jit_bad, gc_bad)
  end
  File.write(File.join(out, "results.json"), JSON.pretty_generate(results))
end

bodies = results.map { _1[:bodies] }.uniq
srand 20261130
boot = lambda do |rounds, f|
  Array.new(2000) { f.(Array.new(rounds.size) { rounds.sample }) }.sort.then { [_1[50], _1[1949]] }
end
by_round = results.group_by { _1[:round] }.values.map { |rs| rs.to_h { [_1[:label], _1] } }
lines = ["# Puma request cohort: #{File.basename(out)}", "",
         "Ruby `#{opt[:ruby]} #{opt[:flags]}`, #{opt[:rounds]} rounds, #{opt[:windows]} windows of #{opt[:requests]} " \
         "requests, paths #{paths.join(' ')}; identical bodies across processes: #{bodies.size == 1}.", "",
         "| Metric | Variant | Base (median of p10) | Change [95%] | A/A [95%] | JIT-flat | GC-free |",
         "| --- | --- | ---: | --- | --- | --- | --- |"]
%i[wall cpu].each do |m|
  aa_f = ->(rs) { median(rs.map { _1["#{base}#2"][m] / _1[base][m] - 1 }) }
  aa = aa_f.(by_round)
  variants.drop(1).each do |v|
    ch_f = ->(rs) { median(rs.flat_map { [_1[v][m] / _1[base][m] - 1, _1[v][m] / _1["#{base}#2"][m] - 1] }) }
    ch = ch_f.(by_round)
    ci, aci = boot.(by_round, ch_f), boot.(by_round, aa_f)
    flat = results.select { [v, base, "#{base}#2"].include?(_1[:label]) }.sum { _1[:jit_bad] }.zero?
    gcf = results.sum { _1[:gc_bad] }.zero?
    lines << format("| %s | %s | %.1f µs | %+.2f%% [%+.2f, %+.2f] | %+.2f%% [%+.2f, %+.2f] | %s | %s |", m, v,
      median(by_round.map { _1[base][m] }) * 1e6, ch * 100, ci[0] * 100, ci[1] * 100, aa * 100, aci[0] * 100,
      aci[1] * 100, flat, gcf)
  end
end
File.write(File.join(out, "table.md"), lines.join("\n") + "\n")
puts lines
