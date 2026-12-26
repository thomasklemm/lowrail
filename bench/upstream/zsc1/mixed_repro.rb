# A class where a share of the instances gets a singleton class (Loofah-decorated nodes, OpenStruct, per-instance
# define_singleton_method): does a guarded send that side-exits for those instances cost more than master's
# dynamic send? Usage: ruby --zjit mixed_repro.rb PERCENT [hash]
#   PERCENT of the receivers get a non-shadowing singleton method; "hash" uses Hash receivers instead of Node.
class Node
  def initialize(v) = @v = v
  def value = @v
  def twice = @v * 2
end
module Decorator; def extra = :x; end
pct = Integer(ARGV.fetch(0))
hash = ARGV[1] == "hash"
make = hash ? ->(i) { { v: i } } : ->(i) { Node.new(i) }
read = hash ? ->(o) { o[:v] + o.size } : ->(o) { o.value + o.twice }
def work(objs, read) = objs.sum { read.(_1) }
# Receivers are made fresh per round, as per-request objects are.
round = lambda do |r|
  objs = Array.new(200) { |i| make.(i) }
  objs.each_with_index { |o, i| o.extend(Decorator) if (i * 7 + r) % 100 < pct }
  work(objs, read)
end
2_000.times { round.(_1) } # warm up and compile
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
20_000.times { round.(_1) }
el = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
s = defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? ? RubyVM::ZJIT.stats : {}
keys = %i[side_exit_count exit_patchpoint_no_singleton_class exit_guard_no_singleton_class exit_guard_type_failure
  send_fallback_singleton_class_seen singleton_class_seen_guard_count invalidation_count compiled_iseq_count]
puts format("%-5s %3d%% %.3fs ", hash ? "hash" : "node", pct, el) + keys.map { "#{_1}=#{s[_1] || 0}" }.join(" ")
