# frozen_string_literal: true

# script/upstream-bench cases: the five README calls.
require_relative "setup"
README_CALLS.each { |name, call| UpstreamBench.report(name, &call) }
