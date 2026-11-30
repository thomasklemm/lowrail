# frozen_string_literal: true

# Production boot to the first served request, attributed to boot phases. Run
# by boot.rb inside a census copy with the census environment (not bundle exec,
# so Bundler.setup is measured too):
#   ruby [--yjit|--zjit] phases.rb KIND APP OUT.json
# KIND plain: no instrumentation (the control for total cost); phases: phase
# accounting of allocated objects and process CPU; callgrind: phases plus one
# Callgrind dump per phase change (run under valgrind; boot.rb sums the dumps).
#
# A phase is charged with what runs while it is the innermost one (exclusive).
# Instrumentation is prepended when a target class or module body first opens
# (TracePoint :class), so nothing is loaded earlier than the app loads it.
# After boot: the first request (GET /), then the census workloads are built
# (their setup requests included) and run once (cycle1), twice more (cycle2,
# cycle3); cycle1 minus cycle3 is the work done lazily on first use.
CPU = Process::CLOCK_PROCESS_CPUTIME_ID
started_cpu = Process.clock_gettime(CPU)
kind, app, out = ARGV
abort "usage: phases.rb plain|phases|callgrind APP OUT_JSON" unless %w[plain phases callgrind].include?(kind) && out
raise "fresh output required" if File.exist?(out)
require "bootcg" if kind == "callgrind"

module BootPhases
  CLOCK = Process::CLOCK_PROCESS_CPUTIME_ID
  # The census copy (cwd); Rails.root would build the application mid-boot.
  APP_ROOT = "#{Dir.pwd}/".freeze
  @on = false
  @cats = [:ruby_start]
  @keys = ["ruby_start"]
  # Per segment (boot, first_request, cycle1..3), then per phase or fine key.
  SEGMENTS = %i[boot first_request cycle1 cycle2 cycle3].freeze
  @acc = SEGMENTS.to_h { |s| [s, Hash.new { |h, k| h[k] = [0, 0.0, 0, 0] }] }
  @fine = SEGMENTS.to_h { |s| [s, Hash.new { |h, k| h[k] = [0, 0.0, 0, 0] }] }
  @segment = :boot
  # Second dimension: the owner of the innermost file being required ("-" outside a require).
  @owners = ["-"]
  @own = SEGMENTS.to_h { |s| [s, Hash.new { |h, k| h[k] = Hash.new { |h2, k2| h2[k2] = [0, 0.0, 0, 0] } }] }
  @dumps = []
  @callgrind = false
  @last = nil

  class << self
    attr_reader :acc, :fine, :dumps, :own

    def start(callgrind)
      @callgrind = callgrind
      @last = [GC.stat(:total_allocated_objects), Process.clock_gettime(CLOCK), GC.stat(:time), GC.count]
      # Everything before this point (VM boot, RubyGems, this file) is ruby_start: Callgrind's first dump.
      if callgrind
        BootCallgrind.dump
        @dumps << "boot/ruby_start"
      end
      @cats = [:probe]
      @keys = ["probe"]
      @main = Thread.current
      @on = true
    end

    def stop
      charge
      @on = false
    end

    def charge
      objects = GC.stat(:total_allocated_objects)
      cpu = Process.clock_gettime(CLOCK)
      gc_ms = GC.stat(:time)
      gcs = GC.count
      last = @last
      a = @acc[@segment][@cats.last]
      f = @fine[@segment][@keys.last]
      o = @own[@segment][@cats.last][@owners.last]
      d0 = objects - last[0]
      d1 = cpu - last[1]
      d2 = gc_ms - last[2]
      d3 = gcs - last[3]
      a[0] += d0; a[1] += d1; a[2] += d2; a[3] += d3
      f[0] += d0; f[1] += d1; f[2] += d2; f[3] += d3
      o[0] += d0; o[1] += d1; o[2] += d2; o[3] += d3
      last[0] = objects; last[1] = cpu; last[2] = gc_ms; last[3] = gcs
    end

    def dump(closing)
      BootCallgrind.dump
      @dumps << "#{@segment}/#{closing}"
    end

    # A top-level segment after boot: its phase is the segment itself.
    def segment(name, &)
      return yield unless @on && Thread.current.equal?(@main)
      charge
      dump(@cats.last) if @callgrind
      @segment = name
      @cats << name
      @keys << name.to_s
      @owners << "-"
      yield
    ensure
      if @on
        charge
        dump(name) if @callgrind
        @cats.pop
        @keys.pop
        @owners.pop
      end
    end

    def enter(cat, key)
      return unless @on && Thread.current.equal?(@main)
      charge
      dump(@cats.last) if @callgrind && @cats.last != cat
      @cats << cat
      @keys << key
      @owners << "-"
    end

    def leave
      return unless @on && Thread.current.equal?(@main)
      charge
      cat = @cats.pop
      @keys.pop
      @owners.pop
      dump(cat) if @callgrind && @cats.last != cat
    end

    def require_enter(path)
      return unless @on && Thread.current.equal?(@main)
      full = path.start_with?("/") ? path : ($LOAD_PATH.resolve_feature_path(path)&.last rescue nil)
      charge
      @owners << owner(full)
    end

    def require_leave
      return unless @on && Thread.current.equal?(@main)
      charge
      @owners.pop
    end

    def phase(cat, key = cat.to_s)
      enter(cat, key)
      yield
    ensure
      leave
    end

    def owner(path)
      return "?" unless path
      if path.match?(%r{/bundler/gems/rails-\h+/})
        "rails"
      elsif path.start_with?(APP_ROOT)
        "app"
      elsif (m = path.match(%r{/gems/([^/]+?)-\d[^/]*/}))
        "gem:#{m[1]}"
      elsif path.include?("/lib/ruby/")
        "ruby"
      else
        "other"
      end
    end

    def wrap(target, meth, cat, private: false, &key)
      mod = Module.new do
        define_method(meth) do |*args, &block|
          BootPhases.enter(cat.respond_to?(:call) ? cat.call(self, args) : cat, key ? key.call(self, args) : meth.to_s)
          begin
            super(*args, &block)
          ensure
            BootPhases.leave
          end
        end
        ruby2_keywords(meth)
        private(meth) if private
      end
      target.prepend(mod)
    end

    def initializer_cat(init)
      case init.name
      when :load_config_initializers then :config_initializers
      when :eager_load! then :eager_load_framework
      else
        path = init.instance_variable_get(:@block)&.source_location&.first
        case owner(path)
        when "rails" then :initializers_rails
        when "app" then :initializers_app
        else :initializers_gems
        end
      end
    end

    def initializer_key(init)
      path = init.instance_variable_get(:@block)&.source_location&.first
      "#{owner(path)}:#{init.name}"
    end
  end

  # Targets, patched when their body first opens.
  TARGETS = {
    "Bundler::Runtime" => ->(m) { BootPhases.wrap(m, :require, :bundler_require) },
    "Rails::Application" => ->(m) { BootPhases.wrap(m, :initialize!, :initialize) },
    "Rails::Initializable::Initializer" => lambda do |m|
      BootPhases.wrap(m, :run, ->(i, _) { BootPhases.initializer_cat(i) }) { |i, _| BootPhases.initializer_key(i) }
    end,
    "Zeitwerk::Loader" => lambda do |m|
      BootPhases.wrap(m, :eager_load, :eager_load_zeitwerk) { |l, _| "zeitwerk:#{l.tag}" }
      BootPhases.wrap(m.singleton_class, :eager_load_all, :eager_load_zeitwerk)
    end,
    "ActiveSupport::LazyLoadHooks" => lambda do |m|
      BootPhases.wrap(m, :execute_hook, :on_load, private: true) do |_, (name, _base, _options, block)|
        loc = block.source_location
        "#{name}@#{BootPhases.owner(loc&.first)}:#{loc && "#{File.basename(loc[0])}:#{loc[1]}"}"
      end
    end,
    "Rails::Application::RoutesReloader" => ->(m) { BootPhases.wrap(m, :reload!, :routes_draw) },
    "ActionDispatch::Routing::RouteSet" => lambda do |m|
      BootPhases.wrap(m, :draw, :routes_draw)
      BootPhases.wrap(m, :eager_load!, :routes_compile)
    end,
    "ActiveRecord::ModelSchema::ClassMethods" => lambda do |m|
      BootPhases.wrap(m, :load_schema!, :schema_load, private: true) { |k, _| "schema:#{k.name}" }
    end,
    "ActiveRecord::ConnectionAdapters::ConnectionPool" => ->(m) { BootPhases.wrap(m, :new_connection, :db_connect) },
    "ActiveRecord::AttributeMethods::ClassMethods" => lambda do |m|
      BootPhases.wrap(m, :define_attribute_methods, :attribute_methods) { |k, _| "attrs:#{k.name}" }
    end,
    "I18n::Backend::Simple::Implementation" => lambda do |m|
      BootPhases.wrap(m, :eager_load!, :i18n_load)
      BootPhases.wrap(m, :init_translations, :i18n_load)
      BootPhases.wrap(m, :reload!, :i18n_load)
    end,
    "TZInfo::DataSource" => ->(m) { BootPhases.wrap(m, :eager_load!, :tzinfo) },
    "ActionView::Template" => ->(m) { BootPhases.wrap(m, :compile!, :template_compile, private: true) },
    "ActiveSupport::Callbacks::CallbackChain" => ->(m) { BootPhases.wrap(m, :compile, :callbacks_compile) },
  }.freeze
end

if kind != "plain"
  patched = {}
  tracer = TracePoint.new(:class) do |tp|
    mod = tp.self
    name = Module.instance_method(:name).bind_call(mod)
    if name && (patch = BootPhases::TARGETS[name]) && !patched[name]
      patched[name] = true
      patch.call(mod)
    end
  end
  tracer.enable
  BootPhases.start(kind == "callgrind")
  # Aliased, not prepended: RubyGems, Bootsnap and Zeitwerk alias Kernel#require
  # after this and end up calling this one for each real require. Ruby's
  # bundled_gems.rb routes Kernel#require through Kernel.require, so both.
  [Kernel, Kernel.singleton_class].each do |target|
    target.module_eval do
      alias_method :boot_phases_original_require, :require
      def require(path)
        BootPhases.require_enter(path.to_s)
        begin
          boot_phases_original_require(path)
        ensure
          BootPhases.require_leave
        end
      end
    end
  end
  Kernel.send(:private, :require, :boot_phases_original_require)
end
phase = ->(cat, &blk) { kind == "plain" ? blk.call : BootPhases.phase(cat, &blk) }
segment = ->(name, &blk) { kind == "plain" ? blk.call : BootPhases.segment(name, &blk) }

phase.call(:bundler_setup) { require "bundler/setup" }

# BOOT_CONFIG_ZJIT=1 (without --zjit): enable ZJIT as config.zjit does, in the
# enable_zjit finisher, after boot.
if ENV["BOOT_CONFIG_ZJIT"] == "1"
  require "active_support/lazy_load_hooks"
  ActiveSupport.on_load(:before_initialize) { config.zjit = true }
end

booted = nil
phase.call(:app_requires) do
  require_relative "../census/harness"
  RailsCensus.boot(app)
end
booted = [Process.clock_gettime(CPU), GC.stat(:total_allocated_objects), GC.count, GC.stat(:time)]
tracer&.disable

marks = { boot: booted }
response = nil
segment.call(:first_request) { response = RailsCensus::Client.new.get("/", expect: (200..399).to_a) }
marks[:first_request] = [Process.clock_gettime(CPU), GC.stat(:total_allocated_objects), GC.count, GC.stat(:time)]
ops = nil
segment.call(:cycle1) do
  ops = RailsCensus.workloads(app).reject { %i[job mailer].include?(_1.kind) }
  ops.each { |op| op.call.call; RailsCensus.reset_side_effects }
end
marks[:cycle1] = [Process.clock_gettime(CPU), GC.stat(:total_allocated_objects), GC.count, GC.stat(:time)]
segment.call(:cycle2) { ops.each { |op| op.call.call; RailsCensus.reset_side_effects } }
marks[:cycle2] = [Process.clock_gettime(CPU), GC.stat(:total_allocated_objects), GC.count, GC.stat(:time)]
segment.call(:cycle3) { ops.each { |op| op.call.call; RailsCensus.reset_side_effects } }
marks[:cycle3] = [Process.clock_gettime(CPU), GC.stat(:total_allocated_objects), GC.count, GC.stat(:time)]

BootPhases.stop if kind != "plain"
jit = if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
  { zjit: true, stats: (RubyVM::ZJIT.stats.select { |_, v| v.is_a?(Numeric) } if RubyVM::ZJIT.stats_enabled?) }
elsif RubyVM::YJIT.enabled?
  { yjit: true }
end
result = {
  app: app, kind: kind, ruby: RUBY_DESCRIPTION, rails: ENV["CENSUS_RAILS_SHA"], mode: RailsCensus.mode,
  eager_load: Rails.application.config.eager_load, first_status: response.status, workloads: ops.map(&:name),
  started_cpu_ms: (started_cpu * 1000).round(1), jit: jit,
  marks: marks.transform_values { |cpu, objects, gcs, gc_ms| { cpu_ms: (cpu * 1000).round(1), objects: objects, gcs: gcs, gc_ms: gc_ms } },
  loaded_features: $LOADED_FEATURES.size, models: (ActiveRecord::Base.descendants.size if defined?(ActiveRecord::Base)),
  routes: Rails.application.routes.routes.size,
}
if kind != "plain"
  conv = ->((objects, cpu, gc_ms, gcs)) { { objects: objects, cpu_ms: (cpu * 1000).round(2), gc_ms: gc_ms, gcs: gcs } }
  result[:phases] = BootPhases.acc.transform_values { |h| h.transform_values(&conv) }
  result[:fine] = BootPhases.fine.transform_values { |h| h.sort_by { |_, v| -v[0] }.first(300).to_h.transform_values(&conv) }
  result[:owners] = BootPhases.own.transform_values { |h| h.transform_values { |o| o.transform_values(&conv) } }
  result[:dumps] = BootPhases.dumps if kind == "callgrind"
end
File.write(out, JSON.generate(result) + "\n")
puts JSON.generate(result.except(:fine, :dumps, :workloads))
# Skip at_exit hooks: with the Kernel#require wrapper above, Sinatra takes this
# file for its app file and would start a server at exit (CodeTriage).
$stdout.flush
exit!(0)
