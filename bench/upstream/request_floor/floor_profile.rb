# frozen_string_literal: true

# Request floor profile: boots the request-floor app in production and measures each workload with census 8's
# sampler under the patched Callgrind (script/cpu-census's Valgrind and cpu_sampler.c), then counts allocations by
# site. Run by floor_run.sh:
#   ruby [--yjit|--zjit] floor_profile.rb APP_DIR NEW_JSON [WORKLOAD...]
# Env: FLOOR_MODE interpreter|yjit|zjit, CENSUS_CPU_EXT (sampler .so), FLOOR_REQUESTS (default 200),
# FLOOR_WARMUP (default 2000), FLOOR_INTERVAL (sample interval in Ir, default 2048).
require "json"
require "objspace"

app_dir, output, *names = ARGV
raise "fresh output required" if File.exist?(output)
mode = ENV.fetch("FLOOR_MODE")
Dir.chdir(app_dir)
ENV.update("RAILS_ENV" => "production", "RACK_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1",
  "BUNDLE_GEMFILE" => File.join(app_dir, "Gemfile"))
ENV.delete("RAILS_LOG_LEVEL")
# The app logs to STDOUT; Puma makes STDOUT sync (mutate_stdout_and_stderr_to_sync_on_write), so one write(2) per line.
STDOUT.reopen(File::NULL, "w")
STDOUT.sync = true
require "bundler/setup"
require File.join(app_dir, "config/application")
Rails.application.config.yjit = mode == "yjit"
require File.join(app_dir, "config/environment")
raise "wrong YJIT mode" unless RubyVM::YJIT.enabled? == (mode == "yjit")
raise "wrong ZJIT mode" unless !!(defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?) == (mode == "zjit")
require ENV.fetch("CENSUS_CPU_EXT")
require "rack/mock"

PATHS = { "GET /up" => "/up", "GET /ok" => "/ok", "GET /items/42" => "/items/42" }.freeze
names = PATHS.keys if names.empty?
app = Rails.application
# Constant request bytes in every process (bench.md, "request inputs captured at boot").
templates = names.to_h do |name|
  [name, Rack::MockRequest.env_for("http://localhost#{PATHS.fetch(name)}", "REMOTE_ADDR" => "127.0.0.1",
    "HTTP_HOST" => "localhost", "HTTP_USER_AGENT" => "k6/1.0 (https://k6.io/)", "HTTP_ACCEPT" => "*/*")]
end

def jit_counters
  return RubyVM::ZJIT.stats.slice(:compiled_iseq_count, :failed_iseq_count, :compiled_side_exit_count, :invalidation_time_ns) if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
  return {} unless RubyVM::YJIT.enabled?
  RubyVM::YJIT.runtime_stats.slice(:compiled_iseq_count, :compiled_block_count, :invalidation_count)
end

count = Integer(ENV.fetch("FLOOR_REQUESTS", "200"))
interval = Integer(ENV.fetch("FLOOR_INTERVAL", "2048"))
seed = 41231
log_level = Rails.logger.level
results = names.map do |name|
  template = templates.fetch(name)
  body = nil
  run = lambda do
    status, _headers, response = app.call(template.dup)
    raise "#{name}: HTTP #{status}" unless status == 200
    response.each { body = _1 }
    response.close if response.respond_to?(:close)
  end
  warmup = Integer(ENV.fetch("FLOOR_WARMUP", "2000"))
  warmup.times { run.call }
  sampled = ->(every) { CensusCpu.measure(seed, every) { count.times { run.call } } }
  # JIT-flat gate as cpu_harness.rb: warm through the measured block until 3 windows in a row compile nothing.
  if mode != "interpreter"
    flat = 0
    50.times do
      GC.start
      before = jit_counters
      sampled.call(0)
      warmup += count
      flat = jit_counters == before ? flat + 1 : 0
      break if flat == 3
    end
  end
  GC.start
  jit_before = jit_counters
  objects_before = GC.stat(:total_allocated_objects)
  gc_before = GC.count
  window = sampled.call(interval)
  objects = GC.stat(:total_allocated_objects) - objects_before
  gc_runs = GC.count - gc_before
  jit_delta = jit_counters.to_h { |k, v| [k, v - jit_before.fetch(k)] }
  frames, stacks = CensusCpu.stacks
  # Allocation sites, outside Valgrind's sampled window.
  GC.start
  ObjectSpace.trace_object_allocations_clear
  GC.disable
  generation = GC.count
  ObjectSpace.trace_object_allocations { count.times { run.call } }
  sites = Hash.new(0)
  ObjectSpace.each_object do |object|
    next unless ObjectSpace.allocation_generation(object) == generation
    klass = Kernel.instance_method(:class).bind_call(object)
    sites[[ObjectSpace.allocation_sourcefile(object), ObjectSpace.allocation_sourceline(object),
      ObjectSpace.allocation_class_path(object), ObjectSpace.allocation_method_id(object), klass&.name]] += 1
  end
  GC.enable
  { workload: name, requests: count, warmup: warmup, interval: interval, body: body,
    ir_per_req: window[:work_ir].fdiv(count), objects_per_req: objects.fdiv(count), gc_runs: gc_runs,
    window: window, jit_delta: jit_delta, jit_flat: jit_delta.values.all?(&:zero?),
    frames: frames, stacks: stacks,
    sites: sites.sort_by { -_2 }.map { |(file, line, cpath, mid, klass), n| [file, line, cpath, mid.to_s, klass, n.fdiv(count)] } }
end
File.write(output, JSON.generate(app: app_dir, mode: mode, ruby: RUBY_DESCRIPTION, rails: Rails.gem_version.to_s,
  log_level: log_level, logger: Rails.logger.broadcasts.map { _1.class.name }, workloads: results) + "\n")
