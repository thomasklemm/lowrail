# frozen_string_literal: true

# Counts, per invalid-form census request, the validation-message work behind
# census 14's error-message lead: Error#message / #full_message calls, the
# generate_message calls and their I18n.translate calls, and how many of those
# translate calls end in a thrown miss. Not a cost measurement.
#   bundle exec ruby count_errors.rb APP [WORKLOAD_PATTERN]   (inside a census app copy)
require_relative "../census/harness"

name, pattern = ARGV
RailsCensus.boot(name)
COUNTS = Hash.new(0)

module CountError
  def message = (COUNTS[:message] += 1; super)
  def full_message = (COUNTS[:full_message] += 1; super)
end
ActiveModel::Error.prepend(CountError)

module CountGenerate
  def generate_message(*) = (COUNTS[:generate_message] += 1; super)
end
ActiveModel::Error.singleton_class.prepend(CountGenerate)

module CountI18n
  def translate(key = nil, throw: false, **options)
    COUNTS[[:translate, caller_locations(1, 1).first.then { "#{File.basename(_1.path)}:#{_1.lineno}" }]] += 1
    COUNTS[:translate_defaults] += Array(options[:default]).size
    missed = true
    result = catch(:exception) { super(key, throw: throw, **options).tap { missed = false } }
    COUNTS[[:thrown_miss, caller_locations(1, 1).first.lineno]] += 1 if throw && missed
    throw(:exception, result) if throw && missed
    result
  end
end
I18n.singleton_class.prepend(CountI18n)

ops = RailsCensus.workloads(name)
ops.select { pattern.nil? || _1.name.include?(pattern) }.each do |op|
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  5.times { run.call }
  COUNTS.clear
  n = 10
  n.times { run.call }
  puts "== #{name} #{op.name}"
  COUNTS.sort_by { -_2 }.each { |k, v| puts format("%8.1f  %s", v.fdiv(n), k.inspect) }
end
