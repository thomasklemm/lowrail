# frozen_string_literal: true

# script/upstream-bench case: an interpolated text after 1,000 others, which p3's cache has no room for.
require_relative "setup"
1000.times { |i| I18n.interpolate("Text #{i} for %{name}", { name: "x" }) }
UpstreamBench.report("t with name:, full cache", &README_CALLS.fetch("t with name:"))
