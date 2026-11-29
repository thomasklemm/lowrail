# frozen_string_literal: true

# The hashie call from issue 665, Hashie::Extensions::SymbolizeKeys.symbolize_keys on a nested Hash, with the same
# per-batch counters as repro.rb. Usage: ruby -I HASHIE/lib [--yjit | --zjit --zjit-stats] hashie_keys.rb [BATCHES] [CALLS]
require 'hashie'
require_relative 'repro_counters'

nested = { 'id' => 1, 'owner' => { 'login' => 'a', 'plan' => { 'name' => 'pro' } }, 'topics' => [{ 'name' => 'ruby' }, { 'name' => 'jit' }] }
batches = (ARGV[0] || 6).to_i
calls = (ARGV[1] || 5_000).to_i
puts RUBY_DESCRIPTION
previous = counters
batches.times do |batch|
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  calls.times { Hashie::Extensions::SymbolizeKeys.symbolize_keys(nested) }
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
  now = counters
  moved = now.select { |k, v| v != previous[k].to_i && !k.to_s.end_with?('_ns') }.map { |k, v| "#{k} +#{v - previous[k].to_i}" }
  puts format('batch %d: %.2f us/call  %s', batch + 1, elapsed * 1e6 / calls, moved.empty? ? 'no counter moved' : moved.join(', '))
  previous = now
end
