# frozen_string_literal: true

# The minimal repro from hashie issue 665 (sferik, 2026-11-29): a false respond_to?(:foo) on one object, then extend
# on it with a module that defines foo. Prints, per batch of calls, the wall time per call and what the running JIT
# counted: YJIT's invalidation_count, or every ZJIT counter that moved and names an invalidation, an exit, a
# compilation or a patch point. Usage: ruby [--yjit | --zjit --zjit-stats] repro.rb [BATCHES] [CALLS]
module M
  def foo; end
end

def step(base)
  h = base.dup
  h.extend(M) unless h.respond_to?(:foo)
end

require_relative 'repro_counters'

batches = (ARGV[0] || 6).to_i
calls = (ARGV[1] || 5_000).to_i
base = { 'a' => 1 }
puts RUBY_DESCRIPTION
previous = counters
batches.times do |batch|
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  calls.times { step(base) }
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
  now = counters
  moved = now.select { |k, v| v != previous[k].to_i && !k.to_s.end_with?('_ns') }.map { |k, v| "#{k} +#{v - previous[k].to_i}" }
  puts format('batch %d: %.2f us/call  %s', batch + 1, elapsed * 1e6 / calls, moved.empty? ? 'no counter moved' : moved.join(', '))
  previous = now
end
