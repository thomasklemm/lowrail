# Counts ZJIT fallbacks for the protected @parent._get(k) on a read through two levels; RUBYLIB=TREE/activesupport/lib:CONCURRENT_RUBY_LIB ruby --zjit-stats-quiet zjit_protected_stats.rb
require "active_support/ordered_options"
base = ActiveSupport::OrderedOptions.new
base.asset_host = "x"
leaf = ActiveSupport::InheritableOptions.new(ActiveSupport::InheritableOptions.new(base))
run = ->(n) { i = 0; while i < n; leaf[:asset_host]; i += 1; end }
run.(100_000)
t = Process.clock_gettime(Process::CLOCK_MONOTONIC); run.(2_000_000); t = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
s = RubyVM::ZJIT.stats
puts "ns/read #{(t / 2e6 * 1e9).round(1)}  " + s.select { |k, v| k.to_s.match?(/send_fallback|dynamic_send|not_optimized|permission/) && v.to_i > 1000 }.inspect
