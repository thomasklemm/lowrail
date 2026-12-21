# frozen_string_literal: true

module UpstreamBench
  def self.report(name, &call)
    run = -> { 100.times { call.call } }
    100.times { run.call }
    jit = RubyVM::ZJIT
    raise unless jit.stats.fetch(:compile_error_out_of_memory).zero?
    jit.reset_stats!
    run.call
    stats = jit.stats.select do |key, value|
      %i[compile_error_out_of_memory compiled_iseq_count failed_iseq_count invalidation_time_ns].include?(key) ||
        (key.to_s.start_with?("send_fallback") && value.positive?)
    end
    puts JSON.generate(side: File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")), ruby: RUBY_DESCRIPTION, name: name, n: 100, stats: stats)
  end
end

require_relative "replay"
