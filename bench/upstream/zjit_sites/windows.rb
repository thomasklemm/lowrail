# frozen_string_literal: true

module ZjitSites
  GATE = %i[compiled_iseq_count compiled_side_exit_count failed_iseq_count invalidation_count invalidation_time_ns compile_error_out_of_memory].freeze
  TOTALS = %i[send_count optimized_send_count dynamic_send_count dynamic_getivar_count dynamic_setivar_count
              dynamic_definedivar_count side_exit_count].freeze
  module_function

  def gate(stats)
    raise "ZJIT ran out of memory" unless stats.fetch(:compile_error_out_of_memory).zero?
    GATE.to_h { [_1, stats.fetch(_1)] }
  end

  def window(op, n)
    RubyVM::ZJIT.reset_stats!
    n.times { op.call.call; RailsCensus.reset_side_effects }
    RubyVM::ZJIT.stats
  end

  def record(name, output, ops, warmup)
    jit = RubyVM::ZJIT
    raise "need ZJIT stats" unless jit.enabled? && jit.stats_enabled?
    only = ENV["CENSUS_ONLY"]&.split(",")
    ops = ops.select { only.include?(_1.name) } if only
    raise "no workloads selected" if ops.empty?
    ops.each { |op| warmup.times { op.call.call; RailsCensus.reset_side_effects } }
    initial = jit.stats
    boot = gate(initial)
    stock = ENV["CENSUS_ZJIT_SITES"] == "stock"
    raise "wrong ZJIT build" if stock == initial.keys.any? { _1.start_with?("site:") }
    rows = ops.map do |op|
      warm = []
      20.times do
        warm << gate(window(op, 5))
        break if warm.size >= 2 && warm.last(2).all? { _1.values.all?(&:zero?) }
      end
      stats = window(op, 5)
      measured = gate(stats)
      counts = stats.slice(*TOTALS)
      counts[:ccall_rb_vm_getinstancevariable] = stats.fetch(:ccall_rb_vm_getinstancevariable, 0)
      stats.each do |key, count|
        next if count.zero?
        if key.start_with?("site:")
          label, path = key.to_s.split(/@(?=\/|<|\()/, 2)
          label, path = key.to_s.split("@", 2) unless path
          site = "#{label}@#{RailsCensus.site_key(path)}"
          counts[site] = counts.fetch(site, 0) + count
        elsif key.match?(/\A(?:exit_|(?:send|getivar|setivar|definedivar)_fallback_)/)
          counts[key] = count
        end
      end
      { workload: op.name, kind: op.kind, ops: 5, warm: warm, measured: measured, counts: counts }
    end
    File.write(output, JSON.generate(app: name, ruby: RUBY_DESCRIPTION, revision: RUBY_REVISION, rails: RailsCensus.rails_sha,
      pid: Process.pid, binary: Digest::SHA256.file(File.exist?("/proc/self/exe") ? "/proc/self/exe" : RbConfig.ruby).hexdigest,
      lock: Digest::SHA256.file(ENV.fetch("BUNDLE_GEMFILE") + ".lock").hexdigest, warmup: warmup, boot: boot, workloads: rows) + "\n")
  end
end
