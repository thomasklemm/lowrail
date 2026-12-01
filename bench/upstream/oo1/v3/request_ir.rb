# OO1 round 3: whole-request Callgrind Ir and objects for census workloads, one fresh process per run (lane.sh).
# Per workload: OO1_WARMUP requests, then under a JIT at least OO1_MIN_WINDOWS windows of 10 requests and on until its
# counters stay flat over three in a row, then an empty window (the seam) and one window of OO1_N requests with GC
# off; a window whose JIT counters moved is kept as rejected and the warm-up and window repeat (at most 4 attempts). The JSON names each
# window's Callgrind dump; table.rb reads Ir per request as (window - seam) / N. Run under
#   valgrind --tool=callgrind --instr-atstart=no ruby -I CGEXT request_ir.rb
# Env: OO1_CORPUS, OO1_APP, OO1_ONLY (workloads, comma-separated), OO1_SHA (Rails commit the copy is bundled for),
# OO1_OUT (JSON path), OO1_N (default 20), OO1_WARMUP (default 100).
sha = ENV.fetch("OO1_SHA")
app = ENV.fetch("OO1_APP")
dir = File.expand_path("../../../../.corpus/#{ENV.fetch("OO1_CORPUS")}-#{app}", __dir__)
suffix = RUBY_PATCHLEVEL < 0 ? "-ruby-#{RUBY_REVISION[0, 10]}" : ""
mode = if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? then "zjit"
elsif RubyVM::YJIT.enabled? then "yjit"
else "interpreter"
end
ENV.update("BUNDLE_GEMFILE" => File.join(dir, "Gemfile.census-#{sha[0, 12]}#{suffix}"), "BUNDLE_FROZEN" => "true",
  "CENSUS_RAILS_SHA" => sha, "CENSUS_MODE" => mode, "APP_HOST" => "localhost")
Dir.chdir(dir)
require "bundler/setup"
require File.expand_path("../../census/harness", __dir__)
require "lowrail_callgrind"
require "json"

RailsCensus.boot(app)
only = ENV.fetch("OO1_ONLY").split(",")
ops = RailsCensus.workloads(app).select { only.include?(_1.name) }
raise "workloads not found: #{only - ops.map(&:name)}" unless ops.size == only.size
ops = only.map { |name| ops.find { _1.name == name } }

counters = lambda do
  if mode == "zjit"
    stats = RubyVM::ZJIT.stats
    stats.slice(:compiled_iseq_count, :failed_iseq_count, :compiled_side_exit_count, :invalidation_count, :invalidation_time_ns)
  elsif mode == "yjit"
    RubyVM::YJIT.runtime_stats.slice(:compiled_iseq_count, :compiled_block_count, :invalidation_count)
  end
end
n = Integer(ENV.fetch("OO1_N", "20"))
dumps = 0
results = ops.map do |op|
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  Integer(ENV.fetch("OO1_WARMUP", "100")).times { run.call }
  warm = 0
  attempts = []
  4.times do
    if (last = counters.call)
      flat = 0
      100.times do
        10.times { run.call }
        warm += 1
        now = counters.call
        flat = now == last ? flat + 1 : 0
        last = now
        break if flat >= 3 && warm >= Integer(ENV.fetch("OO1_MIN_WINDOWS", "20"))
      end
    end
    3.times { GC.start }
    LowrailCallgrindBench.start(false)
    LowrailCallgrindBench.finish
    seam = dumps += 1
    3.times { GC.start }
    raise "GC already disabled" if GC.disable
    before = counters.call
    objects = GC.stat(:total_allocated_objects)
    LowrailCallgrindBench.start(false)
    n.times { run.call }
    LowrailCallgrindBench.finish
    objects = GC.stat(:total_allocated_objects) - objects
    after = counters.call
    GC.enable
    window = dumps += 1
    attempts << { seam_dump: seam, window_dump: window, objects_per_request: objects.fdiv(n), warm_windows: warm,
      gate: before.nil? ? "n/a" : (before == after ? "pass" : "fail"), counters_before: before, counters_after: after }
    break unless attempts.last[:gate] == "fail"
  end
  # The last attempt is the measurement; earlier ones were rejected for a compile inside the window.
  { workload: op.name, n: n, **attempts.last, rejected: attempts[0...-1] }
end
File.write(ENV.fetch("OO1_OUT"), JSON.pretty_generate(app: app, mode: mode, sha: sha, pid: Process.pid,
  ruby: RUBY_DESCRIPTION, get_public: ActiveSupport::OrderedOptions.public_method_defined?(:_get),
  logging: ENV["CENSUS_LOGGING"], results: results) + "\n")
