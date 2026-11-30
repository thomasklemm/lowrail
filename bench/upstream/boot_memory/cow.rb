# frozen_string_literal: true

# Copy-on-write runs: Puma cluster mode with preload_app! over census copies.
#   ruby cow.rb --out DIR --ruby NAME=BIN --config NAME=RUBY:MODE[:config-zjit] --apps LIST
#     [--arms plain,warmup,prefork] [--reps 2] [--workers 4] [--requests 1000] [--detail] [--jobs 4]
# Per run: boot Puma, wait for every worker, scan pages (s0), send 30 real HTTP
# GET / through Puma, warm each worker in turn with --requests census requests
# (in process, through its FIFO thread), scan (s1), warm each again, scan (s2),
# list each worker's Ruby heap pages, optionally dump heaps (--detail), stop.
# Scans run as root (cowscan.rb). Writes OUT/CONFIG/ARM/APP-REP/summary.json.
require "optparse"
require "json"
require "net/http"
require "timeout"
load File.expand_path("../../../script/census", __dir__)
require_relative "cowscan"

opts = { rubies: {}, configs: {}, arms: %w[plain], reps: 2, workers: 4, requests: 1000, jobs: 4, corpus: "censusbm",
  rails: "8b77cc819b9cae8474619b499094fe1fe0df9460" }
OptionParser.new do |o|
  o.on("--out DIR") { opts[:out] = File.expand_path(_1) }
  o.on("--ruby NAME=BIN") { |v| k, b = v.split("=", 2); opts[:rubies][k] = Census.ruby_bin(b) }
  o.on("--config NAME=RUBY:MODE[:config-zjit]") { |v| k, r = v.split("=", 2); opts[:configs][k] = r.split(":") }
  o.on("--apps LIST") { opts[:apps] = _1.split(",") }
  o.on("--arms LIST") { opts[:arms] = _1.split(",") }
  o.on("--reps N", Integer) { opts[:reps] = _1 }
  o.on("--workers N", Integer) { opts[:workers] = _1 }
  o.on("--requests N", Integer) { opts[:requests] = _1 }
  o.on("--jobs N", Integer) { opts[:jobs] = _1 }
  o.on("--detail") { opts[:detail] = true }
end.parse!

HERE = __dir__
SCAN_RUBY = File.join(opts[:rubies].values.first, "ruby")
rails = Census.resolve_rails(opts[:rails])
Census.check_services(opts[:apps])
gemfiles = {}
opts[:apps].product(opts[:rubies].keys).each do |app, rname|
  gemfiles[[app, rname]] = Census.variant(opts[:corpus], app, rails, opts[:rubies][rname])
end

def wait_for(timeout, what)
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
  until (v = yield)
    raise "timeout waiting for #{what}" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    sleep 0.2
  end
  v
end

def read_json(path) = JSON.parse(File.read(path))

def command(dir, pid, cmd, arg = nil, timeout: 1800)
  result = File.join(dir, "#{pid}.#{cmd}.json")
  File.delete(result) if File.exist?(result)
  File.open(File.join(dir, "#{pid}.fifo"), "w") { _1.puts([cmd, arg].compact.join(" ")) }
  data = wait_for(timeout, "#{pid} #{cmd}") { File.exist?(result) && read_json(result) }
  raise "#{pid} #{cmd}: #{data["error"]} #{data["backtrace"]&.first(3)}" if data.is_a?(Hash) && data["error"]
  data
end

def scan(dir, name, pids)
  path = File.join(dir, "#{name}.bin")
  system("sudo", SCAN_RUBY, File.join(HERE, "cowscan.rb"), "snapshot", path, *pids.map(&:to_s), exception: true)
  Marshal.load(File.binread(path))
end

def kb(pages) = pages * 4

def run_one(opts, rails, gemfiles, app, cname, arm, rep, port)
  rname, mode, zjit_config = opts[:configs].fetch(cname)
  bin = opts[:rubies].fetch(rname)
  dir = File.join(opts[:out], cname, arm, "#{app}-#{rep}")
  return if File.exist?(File.join(dir, "summary.json"))
  FileUtils.rm_rf(dir)
  FileUtils.mkdir_p(dir)
  env = Census.env_for(app, bin, rails, gemfiles[[app, rname]]).merge(
    "CENSUS_MODE" => mode, "COW_DIR" => dir, "COW_APP" => app, "COW_ARM" => arm, "COW_PORT" => port.to_s,
    "COW_WORKERS" => opts[:workers].to_s, "COW_DETAIL" => opts[:detail] ? "1" : nil,
    "COW_CONFIG_ZJIT" => zjit_config ? "1" : nil, "COW_PREFORK_REQUESTS" => opts[:requests].to_s,
    "RACK_TIMEOUT_SERVICE_TIMEOUT" => "3600")
  flags = mode == "zjit" && !zjit_config ? "--zjit" : nil
  env["RUBYOPT"] = flags
  log = File.open(File.join(dir, "puma.log"), "w")
  master = Process.spawn(env, "bundle", "exec", "puma", "-C", File.join(HERE, "cow_puma.rb"),
    chdir: Census.app_dir(opts[:corpus], app), out: log, err: log, pgroup: true)
  begin
    workers = wait_for(900, "#{app} workers") do
      ready = Dir[File.join(dir, "*.ready.json")]
      ready.map { Integer(File.basename(_1)[/\A\d+/]) } if ready.size == opts[:workers]
    end.sort
    sleep 3
    pids = [master, *workers]
    s0 = scan(dir, "s0", pids)
    statuses = Hash.new(0)
    30.times do
      http = Net::HTTP.new("127.0.0.1", port)
      res = http.get("/", { "Host" => "localhost", "X-Forwarded-Proto" => "https", "User-Agent" => RailsCensus_UA,
        "Accept" => "text/html" })
      statuses[res.code] += 1
    end
    warm1 = workers.to_h { |pid| [pid, command(dir, pid, "warm", opts[:requests])] }
    s1 = scan(dir, "s1", pids)
    warm2 = workers.to_h { |pid| [pid, command(dir, pid, "warm", opts[:requests])] }
    s2 = scan(dir, "s2", pids)
    heap = workers.to_h { |pid| [pid, command(dir, pid, "pages")] }
    workers.each { |pid| command(dir, pid, "dump") } if opts[:detail]
    master_stats = read_json(File.join(dir, "master.json"))
    summary = { app: app, config: cname, arm: arm, rep: rep, ruby: Census.ruby_description(bin), mode: mode,
      zjit_config: !!zjit_config, workers: opts[:workers], requests_per_round: opts[:requests], http_statuses: statuses,
      master: { pid: master, stats: master_stats, smaps: { s0: s0[master][:smaps_rollup], s1: s1[master][:smaps_rollup], s2: s2[master][:smaps_rollup] } },
      worker: workers.to_h do |pid|
        heap_vpns = heap[pid].flat_map { |base| (0...16).map { (base / 4096) + _1 } }.to_h { [_1, true] }
        [pid, { ready: read_json(File.join(dir, "#{pid}.ready.json")), warm1: warm1[pid], warm2: warm2[pid],
          smaps: { s0: s0[pid][:smaps_rollup], s1: s1[pid][:smaps_rollup], s2: s2[pid][:smaps_rollup] },
          heap_pages_64k: heap[pid].size,
          classes_kb: {
            s0: CowScan.classify(s0[pid], s0[pid], s0[master], s0[master], heap_vpns).transform_values { |h| h.transform_values { kb(_1) } },
            s1: CowScan.classify(s0[pid], s1[pid], s0[master], s1[master], heap_vpns).transform_values { |h| h.transform_values { kb(_1) } },
            s2: CowScan.classify(s0[pid], s2[pid], s0[master], s2[master], heap_vpns).transform_values { |h| h.transform_values { kb(_1) } },
          } }]
      end }
    File.write(File.join(dir, "summary.json"), JSON.pretty_generate(summary))
    Dir[File.join(dir, "*.bin")].each { File.delete(_1) } unless opts[:detail]
  ensure
    Process.kill("TERM", -master) rescue nil
    Timeout.timeout(60) { Process.wait(master) } rescue (Process.kill("KILL", -master) rescue nil)
    Dir[File.join(dir, "*.fifo")].each { File.delete(_1) }
    log.close
  end
end

RailsCensus_UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36"

jobs = Queue.new
# A fixed port per app, so runs of different apps never collide across processes.
PORT_APPS = %w[blog casa codetriage hackatime pingcrm react-starter-kit redprints-cfp writebook].freeze
opts[:apps].each { |app| jobs << [app, 9300 + (PORT_APPS.index(app) || 20 + (app.sum % 50))] }
failed = Queue.new
Array.new([opts[:jobs], opts[:apps].size].min) do
  Thread.new do
    while (job = (jobs.pop(true) rescue nil))
      app, port = job
      (1..opts[:reps]).each do |rep|
        opts[:configs].each_key do |cname|
          opts[:arms].each do |arm|
            run_one(opts, rails, gemfiles, app, cname, arm, rep, port)
            warn "#{app} #{cname} #{arm} #{rep}: done"
          rescue StandardError => e
            warn "#{app} #{cname} #{arm} #{rep}: #{e.class}: #{e.message}"
            failed << [app, cname, arm, rep]
          end
        end
      end
    end
  end
end.each(&:join)
failures = Array.new(failed.size) { failed.pop }
abort "failed: #{failures.inspect}" if failures.any?
puts "done"
