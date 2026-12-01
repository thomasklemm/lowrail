# Protected sends with an explicit receiver per request, per workload and call site, on a Ruby built with
# count.patch (RubyVM.protected_sends, RubyVM.protected_caches). Interpreter only. Run in a census copy (count.rb):
#   bundle exec ruby count_requests.rb APP OUT.json
# Each workload: WARM calls, then N counted calls. Counting stays on during warm-up, so the replayed caller-class
# guard of each shared call cache (protected_caches) starts the measured window in its warm state.
require "json"
app, out = ARGV
warm = Integer(ENV.fetch("PROT_WARM", "20"))
n = Integer(ENV.fetch("PROT_N", "10"))
abort "needs count.patch" unless RubyVM.respond_to?(:protected_sends)
abort "interpreter only" if RubyVM::YJIT.enabled? || (defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?)
caches = RubyVM.respond_to?(:protected_caches)
require File.expand_path("../census/harness", __dir__)
RailsCensus.boot(app)
rows = RailsCensus.workloads(app).map do |op|
  call = op.call
  RubyVM.protected_sends(true)
  warm.times { call.call; RailsCensus.reset_side_effects }
  RubyVM.protected_sends(true)
  RubyVM.protected_caches if caches
  n.times { call.call; RailsCensus.reset_side_effects }
  sites = RubyVM.protected_sends(false)
  cs = caches ? RubyVM.protected_caches : []
  { "workload" => op.name, "n" => n,
    "sites" => sites.map { |path, line, label, callee, type, ok, denied, callers| { "path" => path, "line" => line, "label" => label,
      "callee" => callee, "def_type" => type, "ok" => ok, "denied" => denied, "callers" => callers } },
    "caches" => cs.map { |recv, callee, calls, ncallers, miss_proto, miss_proto2| { "receiver" => recv, "callee" => callee,
      "calls" => calls, "caller_classes" => ncallers, "miss_proto" => miss_proto, "miss_proto2" => miss_proto2 } } }
rescue => e
  RubyVM.protected_sends(false)
  { "workload" => op.name, "error" => "#{e.class}: #{e.message[0, 200]}" }
end
File.write(out, JSON.pretty_generate("app" => app, "ruby" => RUBY_DESCRIPTION, "rails" => Rails.version,
  "rails_dir" => File.dirname(Gem.loaded_specs.fetch("railties").full_gem_path), "warm" => warm, "workloads" => rows) + "\n")
rows.each { |r| puts [r["workload"], r["error"] || r["sites"].sum { _1["ok"] + _1["denied"] } / n.to_f].join("\t") }
