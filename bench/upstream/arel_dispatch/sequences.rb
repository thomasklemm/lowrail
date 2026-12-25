# frozen_string_literal: true

if ARGV.first != "trace"
  load "script/census"
  corpus, bin, archive, app, path = ARGV
  pin = JSON.parse(File.read(File.join(archive, "master/stock/#{app}-zjit.json")))
  dir = Census.app_dir(corpus, app)
  gemfile = File.join(dir, "Gemfile.census-#{pin.fetch('rails')[0, 12]}#{Census.ruby_suffix(bin)}")
  abort "different lock" unless Digest::SHA256.file(gemfile + ".lock").hexdigest == pin.fetch("lock")
  abort "different Ruby" unless Digest::SHA256.file(File.join(bin, "ruby")).hexdigest == pin.fetch("binary")
  env = Census.env_for(app, bin, { "sha" => pin.fetch("rails") }, gemfile)
  env["CENSUS_MODE"] = "zjit"
  exec(env, File.join(bin, "ruby"), "--zjit", "--zjit-exec-mem-size=512", "--zjit-mem-size=1024",
    "-rbundler/setup", File.expand_path(__FILE__), "trace", archive, app, path, chdir: dir)
end

require_relative "../census/harness"
_, archive, app, path = ARGV
RailsCensus.boot(app)
ops = RailsCensus.workloads(app)
names = File.readlines(File.join(archive, "gates.tsv"), chomp: true).filter_map do |line|
  name, workload, lock, *gates = line.split("\t")
  workload if name == app && lock == "same" && gates == ["pass/pass"] * 4
end
names << "GET casa case edit" if app == "casa"
visit = Arel::Visitors::Visitor.instance_method(:visit)
raise "visitor changed" unless File.readlines(visit.source_location.first)[36].strip == "send dispatch_method, object, collector"
nodes = []
trace = TracePoint.new(:line) do |t|
  next unless t.lineno == 37 || t.lineno == 39
  binding = t.binding
  method = binding.local_variable_get(:dispatch_method)
  raise "unexpected send" unless t.lineno == 37 && method.is_a?(Symbol) && /\Avisit_\w+\z/.match?(method)
  nodes << [binding.local_variable_get(:object).class.name, method]
end
warm_all = ENV["CENSUS_WARMUP"]
if warm_all
  ops.each { |op| Integer(warm_all).times { op.call.call; RailsCensus.reset_side_effects } }
end
rows = ops.filter_map do |op|
  next unless names.include?(op.name)
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  10.times { run.call } unless warm_all
  requests = Array.new(5) do
    nodes = []
    trace.enable(target: visit, target_thread: Thread.current) { run.call }
    nodes
  end
  { workload: op.name, requests: requests }
end
raise "missing workloads" unless rows.map { _1[:workload] }.sort == names.sort
File.write(path, JSON.generate(app: app, revision: RUBY_REVISION, rails: RailsCensus.rails_sha, rows: rows))
