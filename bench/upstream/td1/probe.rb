# frozen_string_literal: true

# TD1 request probe: divides each request's server time into categories by
# wrapping the methods that start each kind of work (prepend modules), and
# records per request: wall and thread CPU time, GC time and count, allocated
# objects, JIT compile time, GVL wait (gvltools), and per category the
# exclusive wall time and allocated objects.
#
# Load it from bench/upstream/td1/td1.ru, which wraps the app's own config.ru.
# Control endpoints (handled before the app): /__td1/dump writes the buffered
# records to $TD1_OUT/requests-PID.jsonl and clears them; /__td1/vernier/start
# and /__td1/vernier/stop?name=NAME profile with Vernier (wall mode).
#
# Categories are exclusive: time in a nested category is not counted in its
# parent. Anything inside the app call outside every wrapped method is "rack".
require "json"

module TD1
  CATEGORIES = %i[rack routing controller view serialize ar db pool cache redis log url jobs].freeze
  OUT = ENV.fetch("TD1_OUT", "/tmp/td1")
  # vernier and gvltools, installed per Ruby build: GEM_HOME=~/td1gems-REV10 gem install vernier gvltools
  GEMS = ENV.fetch("TD1_GEMS") { File.expand_path("~/td1gems-#{RUBY_REVISION[0, 10]}") }
  WRAP = ENV.fetch("TD1_WRAP", "1") == "1" # 0: only the outer timer, to price the probe's own cost

  class State
    attr_reader :acc, :alloc, :gvl
    attr_accessor :db_calls, :db_cpu

    def initialize
      @acc = Hash.new(0)
      @alloc = Hash.new(0)
      @gvl = Hash.new(0)
      @stack = []
      @cur = nil
    end

    def active? = !@cur.nil?

    def start
      @acc.clear
      @alloc.clear
      @gvl.clear
      @stack.clear
      @db_calls = 0
      @db_cpu = 0
      @cur = :rack
      @last = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
      @last_a = GC.stat(:total_allocated_objects)
      @last_g = gvl_now
    end

    def finish
      switch(nil)
      @stack.clear
    end

    def push(cat)
      @stack << @cur
      switch(cat)
    end

    def pop = switch(@stack.pop)

    private

    # GVL wait of this thread so far (gvltools), so each category's wall time can be split into
    # time holding the GVL and time waiting for it (a driver call's wall time includes re-acquiring it).
    def gvl_now = defined?(GVLTools::LocalTimer) ? GVLTools::LocalTimer.monotonic_time : 0

    def switch(cat)
      t = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
      a = GC.stat(:total_allocated_objects)
      g = gvl_now
      @acc[@cur] += t - @last
      @alloc[@cur] += a - @last_a
      @gvl[@cur] += g - @last_g
      @cur = cat
      @last = t
      @last_a = a
      @last_g = g
    end
  end

  @records = []
  @lock = Mutex.new

  class << self
    attr_reader :records

    def state = (Thread.current[:td1_state] ||= State.new)

    def record(rec) = @lock.synchronize { @records << rec }

    def dump
      rows = @lock.synchronize { r = @records; @records = []; r }
      Dir.mkdir(OUT) unless Dir.exist?(OUT)
      File.open(File.join(OUT, "requests-#{Process.pid}.jsonl"), "a") { |f| rows.each { f.puts(JSON.generate(_1)) } }
      rows.size
    end

    def jit_compile_ns
      if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
        RubyVM::ZJIT.stats(:compile_time_ns).to_i
      elsif defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
        RubyVM::YJIT.runtime_stats(:compile_time_ns).to_i
      else
        0
      end
    end

    def jit_mode
      return "zjit" if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
      return "yjit" if defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
      "interp"
    end

    # Wraps public, protected or private instance methods of mod in category cat.
    def wrap(mod, cat, *names)
      return unless WRAP
      wrapper = Module.new
      names.each do |name|
        vis = if mod.public_method_defined?(name) then "public"
        elsif mod.protected_method_defined?(name) then "protected"
        elsif mod.private_method_defined?(name) then "private"
        end
        next unless vis
        wrapper.module_eval(<<~RUBY, __FILE__, __LINE__ + 1)
          #{vis} def #{name}(...)
            s = Thread.current[:td1_state]
            return super unless s&.active?
            s.push(#{cat.inspect})
            begin
              super
            ensure
              s.pop
            end
          end
        RUBY
      end
      mod.prepend(wrapper)
      (@wrapped ||= []) << "#{mod}##{names.join(",")} => #{cat}"
    end

    def wrap_singleton(mod, cat, *names) = wrap(mod.singleton_class, cat, *names)

    def const(path) = path.split("::").reduce(Object) { |m, c| m.const_defined?(c, false) ? m.const_get(c, false) : (return nil) }

    attr_reader :wrapped

    def install!
      if ENV["TD1_GVL"] != "0"
        $LOAD_PATH.unshift(*Dir[File.join(GEMS, "gems/gvltools-*/lib")])
        require "gvltools"
        GVLTools::LocalTimer.enable
      end
      $LOAD_PATH.unshift(*Dir[File.join(GEMS, "gems/vernier-*/lib")])

      wrap(ActionDispatch::Journey::Router, :routing, :serve)
      wrap(ActionController::Metal, :controller, :dispatch)
      wrap(ActionView::Template, :view, :render)
      # URL generation (url_for, *_path helpers) wherever it is called from.
      wrap(ActionDispatch::Routing::RouteSet, :url, :generate, :url_for, :path_for)

      # Active Record, Ruby side: query execution, loading and persistence entry points.
      wrap(ActiveRecord::Relation, :ar, :load, :pluck, :calculate, :exists?, :delete_all, :update_all, :find_each)
      wrap_singleton(ActiveRecord::Base, :ar, :find_by_sql, :find, :find_by, :find_by!, :insert_all, :upsert_all)
      wrap(ActiveRecord::Base, :ar, :save, :save!, :destroy, :update, :update!, :update_columns, :touch, :reload, :increment!)
      wrap(ActiveRecord::Associations::Preloader, :ar, :call)
      wrap(ActiveRecord::ConnectionAdapters::AbstractAdapter, :ar, :select_all, :select_value, :select_values, :select_rows,
        :exec_query, :exec_insert, :exec_update, :exec_delete, :execute, :internal_exec_query, :transaction)
      wrap(ActiveRecord::ConnectionAdapters::ConnectionPool, :pool, :checkout)

      # Database driver: time in the driver calls, i.e. the wait for the server
      # (PostgreSQL) or SQLite's own work (in-process, on CPU).
      if (pg = const("PG::Connection"))
        wrap_db(pg, :send_query_prepared, :send_query_params, :send_query, :send_prepare, :get_result, :discard_results,
          :exec, :exec_params, :exec_prepared, :async_exec, :async_exec_params, :async_exec_prepared, :prepare, :describe_prepared)
      end
      if (sq = const("ActiveRecord::ConnectionAdapters::SQLite3Adapter"))
        wrap_db(sq, :perform_query)
      end

      if (store = const("ActiveSupport::Cache::Store"))
        wrap(store, :cache, :fetch, :read, :write, :read_multi, :fetch_multi, :write_multi, :delete, :exist?, :increment, :decrement)
      end
      if (rc = const("RedisClient"))
        wrap(rc, :redis, :call, :call_v, :call_once, :call_once_v, :blocking_call, :blocking_call_v, :pipelined, :multi)
      end
      if (r = const("Redis"))
        wrap(r, :redis, :pipelined, :multi)
      end
      wrap(::Logger, :log, :add)
      wrap(ActiveSupport::BroadcastLogger, :log, :add, :info, :debug, :warn, :error) if const("ActiveSupport::BroadcastLogger")
      wrap(ActiveJob::Base, :jobs, :enqueue) if const("ActiveJob::Base")
      if (sc = const("Sidekiq::Client"))
        wrap(sc, :jobs, :push, :push_bulk)
      end

      # Serialization: Active Model Serializers (0.8 in Discourse, 0.10 in
      # Mastodon), and JSON encoding.
      %w[ActiveModel::Serializer ActiveModel::ArraySerializer ActiveModelSerializers::SerializableResource].each do |c|
        if (k = const(c))
          wrap(k, :serialize, :serializable_hash, :as_json, :to_json, :serializable_array, :serializable_object)
        end
      end
      wrap_singleton(ActiveSupport::JSON, :serialize, :encode, :dump)
      wrap_singleton(::JSON, :serialize, :generate, :dump, :fast_generate)
      wrap_singleton(Oj, :serialize, :dump) if const("Oj")
      wrap_singleton(MultiJson, :serialize, :dump) if const("MultiJson")
      warn "TD1 wrapped #{@wrapped&.size.to_i} method groups (#{jit_mode})"
    end

    def wrap_db(mod, *names)
      return unless WRAP
      wrapper = Module.new
      names.each do |name|
        vis = if mod.public_method_defined?(name) then "public"
        elsif mod.private_method_defined?(name) then "private"
        end
        next unless vis
        wrapper.module_eval(<<~RUBY, __FILE__, __LINE__ + 1)
          #{vis} def #{name}(...)
            s = Thread.current[:td1_state]
            return super unless s&.active?
            s.push(:db)
            c = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond)
            begin
              super
            ensure
              s.db_cpu += Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond) - c
              s.db_calls += 1
              s.pop
            end
          end
        RUBY
      end
      mod.prepend(wrapper)
      (@wrapped ||= []) << "#{mod}##{names.join(",")} => db"
    end
  end

  class Middleware
    def initialize(app) = @app = app

    def call(env)
      path = env["PATH_INFO"]
      return control(env) if path.start_with?("/__td1/")

      s = TD1.state
      gvl0 = defined?(GVLTools::LocalTimer) ? GVLTools::LocalTimer.monotonic_time : 0
      gc = GC.stat
      gc0 = gc[:time]
      gcc0 = gc[:count]
      gcm0 = gc[:major_gc_count]
      jit0 = TD1.jit_compile_ns
      cpu0 = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond)
      a0 = GC.stat(:total_allocated_objects)
      t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
      s.start
      status, headers, body = @app.call(env)
      # Close the body inside the measured time: streamed bodies render here.
      buf = +""
      body.each { buf << _1 }
      body.close if body.respond_to?(:close)
      s.finish
      t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
      a1 = GC.stat(:total_allocated_objects)
      cpu1 = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID, :nanosecond)
      gc = GC.stat
      TD1.record({
        "route" => env["HTTP_X_TD1_ROUTE"] || "#{env["REQUEST_METHOD"]} #{path}",
        "status" => status, "t0" => t0, "wall" => t1 - t0, "cpu" => cpu1 - cpu0,
        "gc_ms" => gc[:time] - gc0, "gc" => gc[:count] - gcc0, "major" => gc[:major_gc_count] - gcm0,
        "alloc" => a1 - a0, "jit" => TD1.jit_compile_ns - jit0,
        "gvl" => defined?(GVLTools::LocalTimer) ? GVLTools::LocalTimer.monotonic_time - gvl0 : nil,
        "db_calls" => s.db_calls, "db_cpu" => s.db_cpu, "bytes" => buf.bytesize, "tid" => Thread.current.native_thread_id,
        "cats" => s.acc.dup, "cat_alloc" => s.alloc.dup, "cat_gvl" => s.gvl.dup,
      })
      [status, headers, [buf]]
    end

    private

    def control(env)
      case env["PATH_INFO"]
      when "/__td1/dump"
        n = TD1.dump
        [200, { "content-type" => "text/plain" }, ["#{n}\n"]]
      when "/__td1/vernier/start"
        require "vernier"
        interval = Rack::Utils.parse_query(env["QUERY_STRING"]).fetch("interval", "500").to_i
        Vernier.start_profile(mode: :wall, interval: interval, allocation_interval: 0, hooks: [])
        [200, { "content-type" => "text/plain" }, ["started #{Process.pid}\n"]]
      when "/__td1/vernier/stop"
        name = Rack::Utils.parse_query(env["QUERY_STRING"]).fetch("name", "profile")
        result = Vernier.stop_profile
        Dir.mkdir(OUT) unless Dir.exist?(OUT)
        path = File.join(OUT, "#{name}-#{Process.pid}.vernier.json")
        File.write(path, result.to_firefox)
        [200, { "content-type" => "text/plain" }, ["#{path}\n"]]
      when "/__td1/info"
        info = { pid: Process.pid, ruby: RUBY_DESCRIPTION, jit: TD1.jit_mode, wrapped: TD1.wrapped,
          rails: Rails.version, threads: Thread.list.size }
        [200, { "content-type" => "application/json" }, [JSON.generate(info)]]
      else
        [404, {}, ["unknown\n"]]
      end
    end
  end
end
