# frozen_string_literal: true

# The control deliberately assumes a populated state, which Rails cannot do.
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
rails = ENV.fetch("IES_RAILS")
require File.join(rails, "activesupport/lib/active_support/isolated_execution_state")

IES = ActiveSupport::IsolatedExecutionState
16.times { |i| IES[i] = true }
IES[:stack] = IES[:pools] = IES["tags"] = true

if tree != rails
  module ActiveSupport::IsolatedExecutionState
    def self.[](key)
      @scope.current.active_support_execution_state[key]
    end
  end
end

# Approximate blog GET article: 54 symbol hits, 8 symbol misses, 5 string hits.
reads = proc do
  IES[:stack]
  IES[:pools]
  IES[:handler]
  IES[:stack]
  IES[:pools]
  IES["tags"]
  IES[:stack]
  IES[:pools]
  IES[:stack]
  IES[:pools]
  IES[:stack]
  IES[:level]
  IES[:pools]
end
UpstreamBench.report("full", &(tree == rails ? reads : proc {}))
UpstreamBench.report("guard", &reads)
