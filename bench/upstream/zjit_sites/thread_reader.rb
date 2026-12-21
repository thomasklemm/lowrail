# frozen_string_literal: true

Thread.attr_accessor :active_support_execution_state
Thread.current.active_support_execution_state = { key: :value }

module CurrentState
  @scope = Thread

  def self.[](key)
    if state = @scope.current.active_support_execution_state
      state[key]
    end
  end
end

# Both sides measure the same final layout. Only the history seen by the compiler differs.
stable = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"
5.times do |i|
  1000.times { CurrentState[:key] } unless stable
  Thread.current.instance_variable_set("@memo#{i}", true)
end
raise unless CurrentState[:key] == :value
UpstreamBench.report("thread") { CurrentState[:key] }
