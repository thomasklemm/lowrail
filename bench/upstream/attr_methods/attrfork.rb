# Per-worker cost of lazily defined attribute methods, as a preforking server sees it.
#
# Boots a census copy in production (eager_load) once, then forks WORKERS children one after another, as Puma's
# cluster mode does after preload_app!. Each child measures, from its first instruction after fork:
#   first  - the first GET /
#   cycle1 - building the census request workloads and running them once (more models reach their first use)
#   cycle2 - the same workloads again (warm control: no attribute methods left to define)
# and, per segment, the process CPU and wall time, allocated objects, and the CPU spent inside the outermost
# define_attribute_methods calls. A last child (all) defines every model's attribute methods after loading every
# schema, the upper bound for a worker that eventually touches every model. One JSON line per child to OUT.
#
#   ruby attrfork.rb APP WORKERS OUT    (run in the census copy, BUNDLE_GEMFILE set to the Rails variant)
app, workers, out = ARGV.fetch(0), Integer(ARGV.fetch(1)), ARGV.fetch(2)
CPU = Process::CLOCK_PROCESS_CPUTIME_ID
WALL = Process::CLOCK_MONOTONIC
require "bundler/setup"
require "json"
if ENV["ATTR_CONFIG_ZJIT"] == "1"
  require "active_support/lazy_load_hooks"
  ActiveSupport.on_load(:before_initialize) { config.zjit = true }
end
require File.expand_path("../census/harness", __dir__)
RailsCensus.boot(app)

module AttrTimer
  def self.reset = (@cpu, @calls, @depth = 0.0, 0, 0)
  def self.add(cpu) = (@cpu += cpu; @calls += 1)
  def self.cpu = @cpu
  def self.calls = @calls
  def self.outermost = @depth.zero?
  def self.depth = @depth
  def self.depth=(d)
    @depth = d
  end
  reset

  def define_attribute_methods
    outer = AttrTimer.outermost
    t = Process.clock_gettime(CPU) if outer
    AttrTimer.depth += 1
    begin
      super
    ensure
      AttrTimer.depth -= 1
      AttrTimer.add(Process.clock_gettime(CPU) - t) if outer
    end
  end
end
ActiveRecord::Base.singleton_class.prepend(AttrTimer)

def models = ActiveRecord::Base.descendants.reject(&:abstract_class?)
def generated = models.count(&:attribute_methods_generated?)

def segment
  GC.start
  c, w, o = Process.clock_gettime(CPU), Process.clock_gettime(WALL), GC.stat(:total_allocated_objects)
  g = GC.count
  AttrTimer.reset
  yield
  { cpu_ms: (Process.clock_gettime(CPU) - c) * 1000, wall_ms: (Process.clock_gettime(WALL) - w) * 1000,
    objects: GC.stat(:total_allocated_objects) - o, gcs: GC.count - g, attr_cpu_ms: AttrTimer.cpu * 1000,
    attr_calls: AttrTimer.calls, generated: generated }
end

raise "attribute methods already defined before fork: #{generated}" if generated > 0
master_gc = GC.stat.slice(:count, :heap_live_slots)
GC.start
File.open(out, "a") do |f|
  f.sync = true
  run = lambda do |kind|
    pid = fork do
      row = { app: app, kind: kind, rails: ENV.fetch("CENSUS_RAILS_SHA")[0, 10], ruby: RUBY_DESCRIPTION,
        jit: (defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? ? "zjit" : RubyVM::YJIT.enabled? ? "yjit" : "interp"),
        models: models.size, master: master_gc }
      if kind == "all"
        ms = models.select { (_1.table_exists? rescue false) }
        row[:schema] = segment { ms.each { _1.send(:load_schema) } }
        row[:attributes] = ms.sum { _1.attribute_names.size }
        if (dump = ENV["ATTR_STACKPROF"])
          $LOAD_PATH.unshift(*Dir[File.join(Gem.default_dir, "gems/stackprof-*/lib")], *Dir[File.join(Gem.default_dir, "extensions/*/*/stackprof-*")])
          require "stackprof"
          StackProf.start(mode: :cpu, interval: 100, raw: true)
        end
        row[:all] = segment { ms.each(&:define_attribute_methods) }
        StackProf.stop.then { StackProf.results(dump) } if dump
      else
        row[:first] = segment { RailsCensus::Client.new.get("/", expect: (200..399).to_a) }
        ops = nil
        row[:cycle1] = segment do
          ops = RailsCensus.workloads(app).reject { %i[job mailer].include?(_1.kind) }
          ops.each { |op| op.call.call; RailsCensus.reset_side_effects }
        end
        row[:cycle2] = segment { ops.each { |op| op.call.call; RailsCensus.reset_side_effects } }
      end
      f.puts JSON.generate(row)
      exit!(0)
    end
    Process.wait(pid)
    raise "worker #{kind} failed" unless $?.success?
  end
  workers.times { run.("worker") }
  run.("all")
end
