# frozen_string_literal: true

# Harness of the uncovered-areas survey (docs/upstream/uncovered-areas-2026-12-30.md), run by run.rb in a census copy:
#   bundle exec ruby [--yjit|--zjit] harness.rb probe|profile|counts|wall APP NEW_JSON
# SURVEY_AREA is logging, conditional or encryption. Each selects the census workloads it needs and their arms:
#   logging      info (as generated) and fatal (as every census)
#   conditional  200 and 304 (the same GET, with the ETag of its first response in If-None-Match)
#   encryption   one arm, the census workload
#   timestamps   main and patch, the second scan for changes of an update left out (UT1); updating workloads only
# profile measures one arm (SURVEY_ARM) with census 8's sampled Callgrind window. wall alternates the arms in one
# process, window by window, so both run on the same heap, layout and JIT code. counts does the same with
# instructions instead of time.
require_relative "../census8/cpu_harness"

module RailsCensus
  AREA = ENV.fetch("SURVEY_AREA")
  Arm = Struct.new(:name, :enter, :call)

  module Survey
    def boot(name)
      super
      return unless generated_logging?
      # Apps that log through $stdout, which the census harness keeps for its own output.
      $stdout.reopen(File::NULL, "w")
      $stdout.sync = true
      @generated = [Rails.logger.level, ActiveRecord::Base.logger]
      # lograge builds its line at any level, and Lobsters gives it a logger of its own, so :fatal also makes it ignore the event.
      @quiet = false
      Lograge.ignore(->(_event) { @quiet }) if defined?(Lograge)
    end

    def workloads(name)
      ops = super
      if AREA == "conditional"
        ENV["CENSUS_APP_NAME"] = name
        ops = ops.select { _1.name.start_with?("GET ") }
        load File.join(__dir__, "conditional_workloads.rb")
        extra = ConditionalWorkloads.respond_to?(name.tr("-", "_")) ? ConditionalWorkloads.public_send(name.tr("-", "_"), self) : []
        ops += extra
      elsif AREA == "encryption"
        load File.join(__dir__, "encryption_workloads.rb")
        ops += EncryptionWorkloads.public_send(name, self) if EncryptionWorkloads.respond_to?(name)
      elsif AREA == "timestamps"
        ActiveRecord::Base.prepend(Timestamps)
        load File.join(__dir__, "encryption_workloads.rb")
        # Sure's census database holds no encrypted columns; its own copy with encryption on does.
        ops += EncryptionWorkloads.public_send(name, self) if name == "docuseal" || name == "sure" && ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"]
        ops = ops.select do |op|
          Timestamps.passes = 0
          2.times { op.call.call; reset_side_effects }
          Timestamps.passes > 0
        end
        raise "no updating workloads" if ops.empty?
      end
      ops
    end

    def selected(name)
      ops = workloads(name)
      return ops unless (only = ENV["CENSUS_ONLY"])
      ops.select { only.split(",").include?(_1.name) }.tap { |found| raise "no workloads selected" if found.empty? }
    end

    def level(value, record_logger)
      -> {
        @quiet = value == :fatal
        Rails.logger.level = value
        SemanticLogger.default_level = value if defined?(SemanticLogger)
        ActiveRecord::Base.logger = record_logger
      }
    end

    def arms(op)
      case AREA
      when "logging"
        [(Arm.new("info", level(*@generated), op.call) if @generated), Arm.new("fatal", level(:fatal, nil), op.call)].compact
      when "conditional"
        etag = nil
        Conditional.etag = nil
        op.call.call
        etag = Conditional.seen
        [Arm.new("200", -> { Conditional.etag = nil }, op.call), Arm.new("304", -> { Conditional.etag = etag }, op.call)]
      when "timestamps"
        [Arm.new("main", -> { Timestamps.patch = false }, op.call), Arm.new("patch", -> { Timestamps.patch = true }, op.call)]
      else
        [Arm.new("base", -> {}, op.call)]
      end
    end

    def run_arm(arm) = (arm.call.call; reset_side_effects)

    # --- probe: what each workload does, once per arm ---
    def probe(name, output)
      rows = selected(name).map do |op|
        5.times { op.call.call; reset_side_effects }
        row = { workload: op.name, kind: op.kind }
        case AREA
        when "encryption"
          Counts.install
          Counts.reset
          run_arm(arms(op).first)
          row.merge!(Counts.values)
        when "conditional"
          texts = []
          arms(op).each do |arm|
            arm.enter.call
            sql = []
            subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, payload| sql << payload[:sql] unless payload[:cached] || payload[:name] == "SCHEMA" }
            run_arm(arm)
            ActiveSupport::Notifications.unsubscribe(subscriber)
            row[arm.name] = { status: Conditional.status, etag: Conditional.seen, body: Conditional.body, queries: sql.size, cache_versions: sql.grep(/MAX\(/i).map { _1[0, 200] } }
            texts << Conditional.text
          end
          # Why a repeated GET isn't a 304: the lines in which its two bodies differ, tags' names and attributes only.
          if row["304"][:status] == 200
            a, b = texts.map { _1.split(/(?<=>)|\n/) }
            row[:differs] = a.zip(b).filter_map { |x, y| x.to_s[0, 60] if x != y }.tally.first(8).to_h
          end
        when "logging"
          Sink.install
          arms(op).first.enter.call
          Sink.lines = lines = []
          run_arm(arms(op).first)
          arms(op).last.enter.call
          Sink.lines = fatal = []
          run_arm(arms(op).last)
          row[:fatal_lines] = fatal.size
          row.merge!(lines: lines.size, bytes: lines.sum(&:bytesize), sample: lines.map { _1[0, 160] }.first(6))
        end
        row
      rescue => e
        { workload: op.name, error: "#{e.class}: #{e.message[0, 200]}" }
      end
      File.write(output, JSON.pretty_generate(rows) + "\n")
    end

    # --- profile: one arm per process ---
    def cpu_measure(op, reset: true)
      arm = arms(op).find { _1.name == ENV.fetch("SURVEY_ARM") } or raise "no arm #{ENV["SURVEY_ARM"]}"
      arm.enter.call
      super(RailsMainCensus4::Op.new(op.name, op.kind, arm.call), reset: reset)
    end

    # --- counts: instructions per request of the measuring thread, arms alternating in one process, GC off in each window ---
    # Every arm is measured SURVEY_REPEATS times; the spread of an arm's own windows is the A/A.
    def counts(name, output)
      require ENV.fetch("CENSUS_CPU_EXT")
      count = Integer(ENV.fetch("CENSUS_REQUESTS", "10"))
      warm = Integer(ENV.fetch("CENSUS_WARMUP", "40"))
      repeats = Integer(ENV.fetch("SURVEY_REPEATS", "3"))
      rows = selected(name).map do |op|
        list = arms(op)
        # Interval 0 runs the same block uncounted; 1 << 40 counts and never samples.
        window = lambda do |arm, interval|
          arm.enter.call
          allow_requests
          GC.start
          GC.disable
          jit = jit_counters
          objects = GC.stat(:total_allocated_objects)
          row = CensusCpu.measure(41231, interval) { count.times { run_arm(arm) } }
          ir = interval == 0 ? 0 : row.fetch(:work_ir)
          objects = GC.stat(:total_allocated_objects) - objects
          GC.enable
          { ir: ir.fdiv(count), objects: objects.fdiv(count), jit: jit_counters.sum { |key, v| (v - jit.fetch(key)).abs } }
        end
        (warm / 10).times { list.each { |arm| arm.enter.call; allow_requests; 10.times { run_arm(arm) } } }
        rounds = 0
        if mode != "interpreter"
          flat = 0
          while flat < 2 && rounds < 8
            flat = list.sum { |arm| window.call(arm, 0)[:jit] } == 0 ? flat + 1 : 0
            rounds += 1
          end
        end
        samples = list.to_h { [_1.name, []] }
        repeats.times { |r| (r.odd? ? list.reverse : list).each { |arm| samples[arm.name] << window.call(arm, 1 << 40) } }
        { workload: op.name, kind: op.kind, requests: count, warm: warm, flat_rounds: rounds, samples: samples }
      end
      File.write(output, JSON.generate(app: name, mode: mode, ruby: RUBY_DESCRIPTION, rails: rails_sha, area: AREA, workloads: rows) + "\n")
    end

    # Mastodon allows 300 statuses in three hours.
    def allow_requests
      return unless defined?(::RateLimiter) && defined?(::RedisConnection)
      ::RedisConnection.pool.with { |redis| redis.scan_each(match: "*rate_limit:*").to_a.each { |key| redis.del(key) } }
    end

    def cpu_now = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID)

    # --- wall: CPU time per request of the measuring thread, arms alternating, GC off in each window ---
    # The first arm runs twice a round (A and A'), which is the A/A. The order rotates and reverses from round to round.
    def wall(name, output)
      rounds = Integer(ENV.fetch("SURVEY_ROUNDS", "12"))
      target = Float(ENV.fetch("SURVEY_WINDOW_MS", "150")) / 1000
      warm = Integer(ENV.fetch("SURVEY_WARM", "400"))
      rows = selected(name).map do |op|
        list = arms(op)
        list = [list.first, list.first, *list.drop(1)] # the first arm twice: its A/A
        names = ["#{list[0].name}", "#{list[0].name}'", *list.drop(2).map(&:name)]
        window = lambda do |arm, n|
          arm.enter.call
          allow_requests
          GC.start
          GC.disable
          jit = jit_counters
          objects = GC.stat(:total_allocated_objects)
          c0 = cpu_now
          w0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          k = 0
          while k < n
            run_arm(arm)
            k += 1
          end
          c1 = cpu_now
          w1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          objects = GC.stat(:total_allocated_objects) - objects
          GC.enable
          moved = jit_counters.sum { |key, v| (v - jit.fetch(key)).abs }
          [(c1 - c0) / n, (w1 - w0) / n, objects.fdiv(n), moved]
        end
        (warm / 20).times { list.uniq.each { |arm| window.call(arm, 10) } }
        n = [(target / window.call(list[0], 10)[0]).round, 3].max
        samples = names.to_h { [_1, []] }
        rounds.times do |round|
          order = (0...list.size).to_a.rotate(round)
          order.reverse! if round.odd?
          order.each { |i| samples[names[i]] << window.call(list[i], n) }
        end
        { workload: op.name, kind: op.kind, requests: n, warm: warm, samples: samples }
      end
      File.write(output, JSON.generate(app: name, mode: mode, ruby: RUBY_DESCRIPTION, rails: rails_sha, area: AREA, workloads: rows) + "\n")
    end
  end
  singleton_class.prepend(Survey)

  # Adds If-None-Match to the census client's requests and keeps the last response's ETag.
  module Conditional
    class << self
      attr_accessor :etag, :seen, :status, :body, :text
    end
    module Client
      def get(path, headers: {}, expect: [200], **kw)
        headers = headers.merge("HTTP_IF_NONE_MATCH" => Conditional.etag) if Conditional.etag
        response = super(path, headers: headers, expect: Conditional.etag ? [*expect, 304] : expect, **kw)
        Conditional.status = response.status
        Conditional.seen = response.headers["etag"]
        Conditional.text = response.body
        Conditional.body = response.body.bytesize
        response
      end
    end
  end
  Client.prepend(Conditional::Client) if AREA == "conditional"

  # Both versions of Timestamp#record_update_timestamps behind one flag, so switching arms invalidates no JIT code.
  module Timestamps
    class << self
      attr_accessor :patch, :passes
    end
    self.passes = 0

    private
      def record_update_timestamps
        Timestamps.passes += 1
        if Timestamps.patch
          if @_touch_record
            current_time = nil

            timestamp_attributes_for_update_in_model.each do |column|
              next if will_save_change_to_attribute?(column)
              break unless should_record_timestamps?
              current_time ||= current_time_from_proper_timezone
              _write_attribute(column, current_time)
            end
          end
        elsif @_touch_record && should_record_timestamps?
          current_time = nil

          timestamp_attributes_for_update_in_model.each do |column|
            next if will_save_change_to_attribute?(column)
            current_time ||= current_time_from_proper_timezone
            _write_attribute(column, current_time)
          end
        end

        yield if block_given?
      end
  end

  # Every line a Logger writes.
  module Sink
    class << self
      attr_accessor :lines
      def install = Logger::LogDevice.include?(self) || Logger::LogDevice.prepend(self)
    end
    def write(message) = (Sink.lines&.push(message.to_s); super)
  end

  # Encryptor calls and the changed_in_place? calls that decrypt, per operation.
  module Counts
    KEYS = %i[encrypt decrypt decrypt_for_dirty nil_dirty].freeze
    class << self
      attr_reader :values
      def reset = @values = KEYS.to_h { [_1, 0] }
      def install
        return if @installed
        @installed = true
        ActiveRecord::Encryption::Encryptor.prepend(Module.new {
          def encrypt(...) = (Counts.values[:encrypt] += 1; super)
          def decrypt(...) = (Counts.values[:decrypt] += 1; super)
        })
        ActiveRecord::Encryption::EncryptedAttributeType.prepend(Module.new {
          def changed_in_place?(raw, value)
            Counts.values[raw.nil? ? :nil_dirty : :decrypt_for_dirty] += 1
            super
          end
        })
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  command, name, output = ARGV
  raise "fresh output required" if File.exist?(output)
  RailsCensus.boot(name)
  case command
  when "probe" then RailsCensus.probe(name, output)
  when "profile" then RailsCensus.cpu_profile(name, output)
  when "counts" then RailsCensus.counts(name, output)
  when "wall" then RailsCensus.wall(name, output)
  else abort "usage: harness.rb probe|profile|counts|wall APP NEW_JSON"
  end
end
