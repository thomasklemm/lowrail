# frozen_string_literal: true

# Reach per census workload, with logging as generated: keys that reach ActiveSupport::ParameterFilter#value_for_key
# (and how many of them reach the case-insensitive regexp, i.e. are not masked by an exact key first), filter calls,
# and Request#POST calls on a request without a body (no media type, content length 0). Counts one run of each
# workload after two warm-up runs. Run like the census harness, inside a census copy (script/census env):
#   CENSUS_LOGGING=generated ... bundle exec ruby filter_reach.rb APP
require_relative "../census/harness"

name = ARGV.fetch(0)
RailsCensus.boot(name)
counts = Hash.new(0)
ActiveSupport::ParameterFilter.prepend(Module.new do
  define_method(:filter) { |params| counts[:filter_calls] += 1; super(params) }
  define_method(:value_for_key) do |key, *rest|
    counts[:keys] += 1
    key_s = key.to_s
    counts[:regexp] += 1 unless (@exact_string_keys && @exact_string_keys[key_s]) || (@exact_line_keys && @exact_line_keys[key_s])
    super(key, *rest)
  end
end)
# request_parameters is an alias of POST, bound to the original method, so both names are wrapped.
ActionDispatch::Request.prepend(Module.new do
  %i[POST request_parameters].each do |m|
    define_method(m) do
      unless has_header?("action_dispatch.request.request_parameters")
        counts[:post_calls] += 1
        counts[:post_bodyless] += 1 if media_type.nil? && content_length.zero?
      end
      super()
    end
  end
end)
filters = Rails.application.config.filter_parameters
rows = RailsCensus.workloads(name).map do |op|
  2.times { op.call.call; RailsCensus.reset_side_effects }
  counts.clear
  op.call.call
  RailsCensus.reset_side_effects
  { workload: op.name, kind: op.kind, **counts }
end
$stdout.puts "REACH " + JSON.generate(app: name, filter_parameters: filters.map(&:inspect), workloads: rows)
