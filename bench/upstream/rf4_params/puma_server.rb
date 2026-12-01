# frozen_string_literal: true

# One Puma::Server with one thread serving the request-floor app in production, logging as generated (STDOUT to
# /dev/null, sync, as under Puma). Two control paths, answered before the app, bracket each timed window:
# /__begin runs GC.start, turns GC off and reads process CPU time and the JIT counters; /__end reads them again,
# turns GC back on and answers JSON. Env: RF4_APP (app dir), BUNDLE_GEMFILE (picks the Rails tree), RF4_PORT_FILE.
ENV["RAILS_ENV"] = "production"
ENV["SECRET_KEY_BASE_DUMMY"] = "1"
ENV["DISABLE_BOOTSNAP"] = "1"
$stdout.reopen(File::NULL, "w")
$stdout.sync = true
require "json"
require File.join(ENV.fetch("RF4_APP"), "config/application")
# Generated production config turns YJIT on at boot; the mode comes from the command line instead.
Rails.application.config.yjit = false
require File.join(ENV.fetch("RF4_APP"), "config/environment")
require "puma"
require "puma/server"

jit = if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
  inv = (RubyVM::ZJIT.stats || {}).key?(:invalidation_count) ? :invalidation_count : :invalidation_time_ns
  keys = [:compiled_iseq_count, :failed_iseq_count, :compiled_side_exit_count, inv]
  -> { (RubyVM::ZJIT.stats || {}).values_at(*keys) }
elsif defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
  -> { RubyVM::YJIT.runtime_stats.values_at(:compiled_iseq_count, :compiled_block_count, :invalidation_count) }
end
cpu = -> { Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) }
state = {}
ok = { "content-type" => "text/plain" }
control = {
  "/__begin" => lambda do
    GC.start
    GC.disable
    state[:gc] = GC.count
    state[:jit] = jit&.call
    state[:cpu] = cpu.call
    [200, ok, ["ok"]]
  end,
  "/__end" => lambda do
    c = cpu.call - state[:cpu]
    after = jit&.call
    moved = after && state[:jit].zip(after).sum { |b, a| b && a ? (a - b).abs : Float::INFINITY }
    gc = GC.count - state[:gc]
    GC.enable
    [200, ok, [JSON.generate(cpu: c, jit_moved: moved, gc: gc)]]
  end,
}.freeze
rails = Rails.application
app = ->(env) { (c = control[env["PATH_INFO"]]) ? c.call : rails.call(env) }
# Puma closes a keep-alive connection after max_keep_alive (999) requests; the client keeps one for the process.
server = Puma::Server.new(app, nil, min_threads: 1, max_threads: 1, max_keep_alive: Float::INFINITY)
server.add_tcp_listener("127.0.0.1", 0)
server.run
File.write(ENV.fetch("RF4_PORT_FILE"), JSON.generate(port: server.connected_ports.first, pid: Process.pid,
  ruby: RUBY_DESCRIPTION, rails_path: Gem.loaded_specs["actionpack"].full_gem_path))
sleep
