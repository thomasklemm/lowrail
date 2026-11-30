# frozen_string_literal: true

# Tables from floor_profile.rb runs: per workload and mode, instructions and objects per request with their A/A
# (reps a and b), split into work categories. A sample goes to the innermost frame on its stack that a rule
# matches (ActiveSupport::Callbacks matches none, so callback work lands on whoever runs the callbacks: the executor
# or the controller). An allocation goes by the method that made it.
#   ruby floor_table.rb DIR [--sites WORKLOAD MODE APP]
require "json"

RULES = [
  ["log: IO write", /\ALogger::LogDevice#|\AIO#write\z/],
  ["log: formatting", /Formatter#call|Logger#format_message|Logger#format_severity|SimpleFormatter|\ATime#strftime\z|ColorizeLogging#(color|mode_from)/],
  ["log: TaggedLogging", /TaggedLogging/],
  ["log: broadcast", /BroadcastLogger#/],
  ["log: Logger level/add", /\ALogger#|LoggerThreadSafeLevel|LoggerSilence|ColorizeLogging/],
  ["log: SilenceRequest", /Rails::Rack::SilenceRequest#/],
  ["log: Rails::Rack::Logger", /Rails::Rack::Logger#/],
  ["log: subscribers (messages)", /LogSubscriber/],
  ["structured events", /EventReporter|StructuredEventSubscriber/],
  ["instrumentation", /ActiveSupport::Notifications|ActiveSupport::Subscriber#|ActiveSupport::Benchmark|ControllerRuntime#|ActionController::Instrumentation#|AbstractController::Logger/],
  ["executor & reloader", /ExecutionWrapper|ActionDispatch::Executor#|ActionDispatch::Callbacks#|Reloader|ExecutionContext|IsolatedExecutionState|CurrentAttributes|QueryCache|ActiveRecord::Base\.connection_handler|ConnectionPool|ConnectionHandler/],
  ["params", /Parameters|ParamsWrapper|ParameterFilter|QueryParser|Request::Utils|Request#(GET|POST|query_parameters|request_parameters|query_string)\z|Http::Parameters/],
  ["routing", /ActionDispatch::Journey|ActionDispatch::Routing::/],
  ["controller callbacks", /AbstractController::Callbacks#/],
  ["rendering & formats", /Render|ActionView::|Mime|MimeNegotiation|\AJSON|ActiveSupport::JSON|ToJsonWithActiveSupportEncoder|#as_json\z|#to_json\z|BasicImplicitRender|ActionController::ApiRendering/],
  ["response & headers", /ActionDispatch::Response|Rack::Headers|Rack::ETag#|Rack::ConditionalGet#|Rack::Head#|Rack::Runtime#|DefaultHeaders|Digest|SecureRandom|ActionDispatch::RequestId#|Rack::BodyProxy#|Rack::Utils|ActionController::(ConditionalGet|Head|DataStreaming)/],
  ["RemoteIp", /RemoteIp/],
  ["request object", /ActionDispatch::Request|Rack::Request|build_request|env_config|ActionDispatch::Http::(URL|Headers|Cache|MimeNegotiation)/],
  ["static files", /ActionDispatch::Static#|ActionDispatch::FileHandler#/],
  ["controller dispatch & action", /ActionController::|AbstractController::|ItemsController|OkController|Rails::HealthController/],
  ["other middleware", /ActionDispatch::|\ARack::|Rails::Engine|Rails::Application|LocalCache/],
].freeze
CATEGORIES = RULES.map(&:first) + ["other (Ruby core, gems)", "harness"]

def category(label, path)
  return "harness" if path.to_s.end_with?("floor_profile.rb")
  RULES.each { |name, re| return name if re.match?(label.to_s) }
  nil
end

def sample_category(stack, frames)
  stack.each do |id, _line|
    path, label, = frames[id]
    cat = category(label, path)
    return cat if cat
  end
  "other (Ruby core, gems)"
end

# Allocations by the file that made them (allocation_class_path names the C method for C allocations).
FILE_RULES = [
  ["log: IO write", %r{/logger/log_device\.rb\z}],
  ["log: formatting", %r{/logger/formatter\.rb\z|active_support/logger\.rb\z}],
  ["log: TaggedLogging", /tagged_logging\.rb\z/],
  ["log: broadcast", /broadcast_logger\.rb\z/],
  ["log: Logger level/add", %r{/logger\.rb\z|logger_thread_safe_level|logger_silence|colorize_logging}],
  ["log: SilenceRequest", /silence_request\.rb\z/],
  ["log: Rails::Rack::Logger", %r{rails/rack/logger\.rb\z}],
  ["log: subscribers (messages)", /log_subscriber\.rb\z/],
  ["structured events", /event_reporter\.rb\z|structured_event_subscriber\.rb\z/],
  ["instrumentation", %r{notifications(/|\.rb)|active_support/subscriber\.rb|metal/instrumentation\.rb|controller_runtime\.rb|active_support/benchmark}],
  ["executor & reloader", /execution_wrapper|middleware\/executor|middleware\/callbacks|reloader|execution_context|isolated_execution_state|current_attributes|query_cache/],
  ["params", /parameters\.rb\z|params_wrapper|parameter_filter|param_builder|query_parser|request\/utils/],
  ["routing", %r{journey/|routing/|routing\.rb}],
  ["controller callbacks", %r{abstract_controller/callbacks}],
  ["rendering & formats", %r{render|action_view/|mime_type|mime_negotiation|/json/|json\.rb\z|to_json|core_ext/object/json}],
  ["response & headers", %r{http/response\.rb|rack/(etag|conditional_get|head|runtime|body_proxy|headers)\.rb|request_id\.rb|http/cache\.rb|securerandom|random/formatter|default_headers|digest}],
  ["RemoteIp", /remote_ip\.rb|ipaddr\.rb/],
  ["request object", %r{http/request\.rb|rack/request\.rb|http/url\.rb|http/headers\.rb|rails/engine\.rb|rails/application\.rb|rack/utils\.rb|timev}],
  ["static files", %r{middleware/static\.rb|rack/mime\.rb}],
  ["controller dispatch & action", %r{action_controller/|abstract_controller/|app/controllers/}],
  ["other middleware", %r{action_dispatch/|/rack-\d|local_cache}],
].freeze

def alloc_category(file, _cpath, _mid)
  return "harness" if file.to_s.end_with?("floor_profile.rb")
  FILE_RULES.each { |name, re| return name if re.match?(file.to_s) }
  "other (Ruby core, gems)"
end

dir = ARGV.fetch(0)
runs = Dir["#{dir}/*.json"].map do |path|
  app, mode, rep = File.basename(path, ".json").split(/-(?=interpreter|yjit|zjit)|-(?=[ab]\z)/)
  [app, mode, rep, JSON.parse(File.read(path))]
end
ruby = runs.first&.last&.fetch("ruby")

cells = Hash.new { |h, k| h[k] = {} }
runs.each do |app, mode, rep, run|
  run["workloads"].each do |w|
    frames = w["frames"]
    total = w["stacks"].sum { _2 }
    ir = Hash.new(0.0)
    w["stacks"].each { |stack, n| ir[sample_category(stack, frames)] += n.fdiv(total) * w["ir_per_req"] }
    obj = Hash.new(0.0)
    w["sites"].each { |file, _line, cpath, mid, _klass, n| obj[alloc_category(file, cpath, mid)] += n }
    cells[[w["workload"], mode, app]][rep] = { ir: w["ir_per_req"], objects: w["objects_per_req"], flat: w["jit_flat"],
      cat_ir: ir, cat_obj: obj, gc: w["gc_runs"], samples: total }
  end
end

if ARGV[1] == "--sites"
  _, _, workload, mode, app = ARGV
  run = runs.find { _1[0] == app && _1[1] == mode && _1[2] == "a" }.last
  w = run["workloads"].find { _1["workload"] == workload }
  w["sites"].first(80).each { |file, line, cpath, mid, klass, n| printf("%6.2f %-28s %s#%s %s:%d\n", n, alloc_category(file, cpath, mid), cpath, mid, file.to_s.sub(%r{.*/(gems|rails-main)/}, ""), line) }
  exit
end

pct = ->(a, b) { b.zero? ? 0.0 : 100.0 * (a - b) / b }
puts "# #{ruby}"
puts
workloads = cells.keys.map(&:first).uniq
modes = %w[interpreter yjit zjit] & cells.keys.map { _1[1] }.uniq
apps = cells.keys.map(&:last).uniq.sort
puts "## Totals per request (mean of reps a and b; A/A = |a − b| / mean)"
puts
puts "| Workload | Mode | App | Instructions | A/A | Objects | A/A | JIT-flat | GC runs |"
puts "| --- | --- | --- | ---: | ---: | ---: | ---: | --- | ---: |"
workloads.each do |wl|
  modes.each do |mode|
    apps.each do |app|
      c = cells[[wl, mode, app]]
      next if c.empty?
      ir = c.values.sum { _1[:ir] } / c.size
      ob = c.values.sum { _1[:objects] } / c.size
      aa = c.size == 2 ? (c["a"][:ir] - c["b"][:ir]).abs / ir * 100 : nil
      aao = c.size == 2 ? (c["a"][:objects] - c["b"][:objects]).abs : nil
      printf("| %s | %s | %s | %d | %s | %.1f | %s | %s | %s |\n", wl, mode, app, ir, aa ? format("%.2f%%", aa) : "–", ob,
        aao ? format("%.2f", aao) : "–", c.values.map { _1[:flat] ? "yes" : "no" }.join("/"), c.values.map { _1[:gc] }.join("/"))
    end
  end
end

apps.each do |app|
  puts
  puts "## Breakdown, #{app}: instructions per request by category (mean of reps), and objects per request"
  workloads.each do |wl|
    puts
    puts "### #{wl}"
    puts
    head = modes.map { "#{_1} Ir | %" }.join(" | ")
    puts "| Category | #{head} | objects (interp) |"
    puts "| --- | #{modes.map { "---: | ---:" }.join(" | ")} | ---: |"
    rows = CATEGORIES.map do |cat|
      vals = modes.map do |mode|
        c = cells[[wl, mode, app]]
        next [0, 0] if c.empty?
        ir = c.values.sum { _1[:cat_ir][cat] } / c.size
        [ir, 100 * ir / (c.values.sum { _1[:ir] } / c.size)]
      end
      ci = cells[[wl, "interpreter", app]]
      obj = ci.empty? ? 0 : ci.values.sum { _1[:cat_obj][cat] } / ci.size
      [cat, vals, obj]
    end
    rows.each do |cat, vals, obj|
      next if vals.all? { _1[0] < 1 } && obj < 0.05
      puts "| #{cat} | #{vals.map { format("%d | %.1f%%", _1[0], _1[1]) }.join(" | ")} | #{format("%.1f", obj)} |"
    end
    tot = modes.map { |mode| c = cells[[wl, mode, app]]; c.empty? ? 0 : c.values.sum { _1[:ir] } / c.size }
    ci = cells[[wl, "interpreter", app]]
    puts "| **total** | #{tot.map { format("**%d** | 100%%", _1) }.join(" | ")} | **#{format("%.1f", ci.values.sum { _1[:objects] } / [ci.size, 1].max)}** |"
  end
end

if apps.include?("floorapp") && apps.include?("floorapp-fatal")
  puts
  puts "## Logging as generated against :fatal (same Ruby, same mode)"
  puts
  puts "| Workload | Mode | Generated Ir | :fatal Ir | Δ | Δ % of generated | A/A gen | A/A fatal | Δ objects | A/A objects |"
  puts "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
  workloads.each do |wl|
    modes.each do |mode|
      g = cells[[wl, mode, "floorapp"]]
      f = cells[[wl, mode, "floorapp-fatal"]]
      next if g.size < 2 || f.size < 2
      gi = (g["a"][:ir] + g["b"][:ir]) / 2
      fi = (f["a"][:ir] + f["b"][:ir]) / 2
      go = (g["a"][:objects] + g["b"][:objects]) / 2
      fo = (f["a"][:objects] + f["b"][:objects]) / 2
      printf("| %s | %s | %d | %d | %d | %.1f%% | %.2f%% | %.2f%% | %.1f | %.2f/%.2f |\n", wl, mode, gi, fi, gi - fi, 100 * (gi - fi) / gi,
        (g["a"][:ir] - g["b"][:ir]).abs / gi * 100, (f["a"][:ir] - f["b"][:ir]).abs / fi * 100, go - fo,
        (g["a"][:objects] - g["b"][:objects]).abs, (f["a"][:objects] - f["b"][:objects]).abs)
    end
  end
end
