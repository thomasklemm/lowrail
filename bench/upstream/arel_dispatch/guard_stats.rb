# frozen_string_literal: true

require_relative "../zjit_sites/windows"

module UpstreamBench
  def self.report(name, &call)
    jit = RubyVM::ZJIT
    run = ->(n) { n.times { call.call } }
    run.call(150)
    ZjitSites.gate(jit.stats)
    jit.reset_stats!
    run.call(40)
    stats = jit.stats
    puts JSON.generate(side: File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")), page: name, revision: RUBY_REVISION,
      gate: ZjitSites.gate(stats), sends: stats.fetch(:send_fallback_send_not_optimized_method_type_optimized),
      dynamic: stats.fetch(:dynamic_send_count), exits: stats.fetch(:side_exit_count))
  end
end

require_relative "guarded"
