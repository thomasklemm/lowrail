# frozen_string_literal: true

# Loaded by cow.ru in the Puma master (preload_app!). COW_DIR is the run's
# directory. COW_ARM: plain (as apps run), warmup (Process.warmup before fork),
# prefork (census workloads COW_PREFORK_CYCLES times in the master, then
# Process.warmup). COW_DETAIL=1 traces allocations from boot, dumps the master's
# heap before fork and each worker's on request (cow.rb).
#
# Each worker starts one thread that reads commands from its FIFO
# (COW_DIR/PID.fifo) and writes COW_DIR/PID.CMD.json when done:
#   warm N   - run the census request workloads in process (Rack::Test, as the
#              census does) until N requests are done
#   dump     - ObjectSpace.dump_all to COW_DIR/PID.heap.json
#   pages    - list the 64 KiB-aligned Ruby heap pages holding visible objects
require "json"
require "objspace"

module CowHooks
  DIR = ENV.fetch("COW_DIR")
  APP = ENV.fetch("COW_APP")
  ARM = ENV.fetch("COW_ARM", "plain")
  module_function

  def boot
    ObjectSpace.trace_object_allocations_start if ENV["COW_DETAIL"] == "1"
    if ENV["COW_CONFIG_ZJIT"] == "1"
      require "active_support/lazy_load_hooks"
      ActiveSupport.on_load(:before_initialize) { config.zjit = true }
    end
    require File.expand_path("../census/harness", __dir__)
    RailsCensus.boot(APP)
  end

  def write(name, data)
    path = File.join(DIR, name)
    File.write(path + ".tmp", JSON.generate(data))
    File.rename(path + ".tmp", path)
  end

  def stats
    { pid: Process.pid, gc: GC.stat.slice(:count, :major_gc_count, :heap_live_slots, :heap_eden_pages, :total_allocated_objects,
        :old_objects, :heap_free_slots, :time), gc_compact: GC.latest_compact_info,
      yjit: (RubyVM::YJIT.runtime_stats.slice(:code_region_size, :yjit_alloc_size, :compiled_iseq_count) if RubyVM::YJIT.enabled?),
      zjit: (defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? ? RubyVM::ZJIT.stats.select { |k, v| v.is_a?(Numeric) && k.to_s.match?(/bytes|count|size/) } : nil) }
  end

  # Workloads are built again for every round: building one worker's set logs
  # in again and can end another worker's session (react-starter-kit).
  def run_cycles(requests)
    @ops = RailsCensus.workloads(APP).reject { %i[job mailer].include?(_1.kind) || SKIP.fetch(APP, []).include?(_1.name) }
    done = 0
    while done < requests
      @ops.each do |op|
        op.call.call
        RailsCensus.reset_side_effects
        done += 1
        break if done >= requests
      end
    end
    done
  end

  # Workloads that add rows a measured page lists (as in memory_main).
  SKIP = { "writebook" => ["POST page (turbo_stream)"], "sure" => ["POST api transaction"] }.freeze

  def before_fork
    if ARM == "prefork"
      run_cycles(Integer(ENV.fetch("COW_PREFORK_REQUESTS", "1000")))
    end
    Process.warmup if %w[warmup prefork].include?(ARM)
    if ENV["COW_DETAIL"] == "1"
      GC.start
      File.open(File.join(DIR, "master.heap.json"), "w") { ObjectSpace.dump_all(output: _1) }
    end
    write("master.json", stats.merge(arm: ARM))
  end

  def worker_boot
    pid = Process.pid
    fifo = File.join(DIR, "#{pid}.fifo")
    File.mkfifo(fifo)
    Thread.new do
      loop do
        File.foreach(fifo) do |line|
          cmd, arg = line.split
          case cmd
          when "warm"
            started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
            n = run_cycles(Integer(arg))
            write("#{pid}.warm.json", stats.merge(requests: n, seconds: Process.clock_gettime(Process::CLOCK_MONOTONIC) - started))
          when "dump"
            File.open(File.join(DIR, "#{pid}.heap.json"), "w") { ObjectSpace.dump_all(output: _1) }
            write("#{pid}.dump.json", stats)
          when "pages"
            pages = {}
            ObjectSpace.each_object { |o| pages[ObjectSpace.dump(o)[/"address":"0x(\h+)"/, 1].to_i(16) & ~0xFFFF] = true }
            write("#{pid}.pages.json", pages.keys)
          end
        rescue Exception => e # rubocop:disable Lint/RescueException
          write("#{pid}.#{cmd}.json", error: "#{e.class}: #{e.message}", backtrace: e.backtrace&.first(15))
        end
      end
    end
    write("#{pid}.ready.json", stats)
  end
end
