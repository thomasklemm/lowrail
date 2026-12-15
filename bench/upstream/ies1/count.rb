# frozen_string_literal: true

require_relative "../census/harness"

RailsCensus.boot("blog")
puts [RUBY_DESCRIPTION, RailsCensus.rails_sha, Rails.logger.level].join("\t")

module Reads
  COUNTS = Hash.new(0)

  def [](key)
    stack = caller_locations(1)
    loc = stack.first
    hook = stack.find { |frame| frame.path.end_with?("/active_support/execution_wrapper.rb") && %w[run complete].include?(frame.base_label) }
    state = context.active_support_execution_state
    kind = state ? (state.key?(key) ? :hit : :miss) : :absent
    COUNTS[[loc.path.delete_prefix(RailsCensus.rails_dir + "/"), loc.lineno, loc.label, key.class, kind,
      stack[1].label, hook&.base_label || "-"]] += 1
    super
  end
end

ActiveSupport::IsolatedExecutionState.singleton_class.prepend(Reads)
RailsCensus.workloads("blog").each do |op|
  5.times { op.call.call; RailsCensus.reset_side_effects }
  2.times do |round|
    Reads::COUNTS.clear
    10.times do
      op.call.call
      RailsCensus.reset_side_effects
    end
    puts [op.name, round, Reads::COUNTS.values.sum.fdiv(10)].join("\t")
    Reads::COUNTS.sort_by { -_2 }.each { |key, n| puts [n.fdiv(10), *key].join("\t") }
  end
end
