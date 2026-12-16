# frozen_string_literal: true

require_relative "../census/harness"
app, *names = ARGV
RailsCensus.boot(app)
puts JSON.generate(app: app, rails: RailsCensus.rails_sha, ruby: RUBY_DESCRIPTION)
counts = Hash.new(0)
messages = []
trace = TracePoint.new(:call) do |tp|
  next unless tp.defined_class.name&.start_with?("Arel::Collectors::")
  name = "#{tp.defined_class.name.split('::').last}##{tp.method_id}"
  if tp.defined_class == Arel::Collectors::Composite
    case tp.method_id
    when :<< then messages << tp.binding.local_variable_get(:str).bytesize
    when :retryable= then messages << tp.binding.local_variable_get(:retryable)
    when :add_binds then messages << [tp.binding.local_variable_get(:binds).size]
    else messages << tp.method_id
    end
  end
  name += ":#{tp.self.instance_variables.join(',')}" if name == "Composite#<<"
  counts[name] += 1
end
RailsCensus.workloads(app).each do |op|
  next unless names.include?(op.name)
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  20.times { run.call }
  2.times do
    counts.clear
    traces = 10.times.map do
      messages.clear
      trace.enable { run.call }
      messages.dup
    end
    puts JSON.generate(workload: op.name, ops: 10, calls: counts, messages: traces.uniq)
  end
end
