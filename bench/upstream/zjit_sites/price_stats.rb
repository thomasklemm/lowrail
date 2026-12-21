# frozen_string_literal: true

require_relative "rank"

module UpstreamBench
  def self.report(name, &call)
    jit = RubyVM::ZJIT
    run = ->(n) { n.times { call.call } }
    run.call(3000)
    ZjitSites.gate(jit.stats)
    jit.reset_stats!
    run.call(100)
    stats = jit.stats
    puts JSON.generate(name: name, side: File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")), n: 100,
      gate: ZjitSites.gate(stats), sites: stats.select { |key, _| key.start_with?("site:") })
  end
end

require_relative ARGV.fetch(0, "price")
