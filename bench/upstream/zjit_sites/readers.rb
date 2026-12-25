# frozen_string_literal: true

require_relative "windows"

jit = RubyVM::ZJIT
3.times { ZjitSites.gate(jit.stats) }
case ARGV.fetch(0)
when "single", "mixed"
  require File.join(ENV.fetch("LOWRAIL_RAILS"), "activerecord/lib/arel/collectors/composite")
  class Sink
    attr_accessor :retryable
    attr_reader :n
    def initialize = @n = 0
    def <<(part) = @n += part
  end

  sinks = Array.new(4) { Sink.new }
  collectors = sinks.each_slice(2).map { |l, r| Arel::Collectors::Composite.new(l, r) }
  collectors.each { _1.retryable = true }
  collectors.first.preparable = true
  collectors.last.preparable = true if ARGV.first == "single"
  run = ->(n) { n.times { collectors.each { |collector| collector << 1 } } }
  run.call(3000)
  ZjitSites.gate(jit.stats)
  jit.reset_stats!
  run.call(500)
  stats = jit.stats
  result = sinks.map(&:n)
  raise unless result == [3500] * 4
when "loop", "other"
  class Point
    attr_reader :x
    def initialize(x) = @x = x
  end

  OFFSET = 10
  def shifted(point) = point.x + OFFSET

  point = Point.new(1)
  shifted(point); shifted(point)
  Object.send(:remove_const, :OFFSET)
  OFFSET = 20
  shifted(point); shifted(point)
  ZjitSites.gate(jit.stats)
  jit.reset_stats!
  i = 0; while i < 1000; shifted(point); i += 1; end
  stats = jit.stats
  result = [i, shifted(point)]
  if ARGV.first == "other"
    other = Point.allocate
    other.instance_variable_set(:@y, true)
    other.instance_variable_set(:@x, 2)
    jit.reset_stats!
    result << shifted(other)
    stats = jit.stats
  end
  raise unless result == (ARGV.first == "loop" ? [1000, 21] : [1000, 21, 22])
else
  abort "expected single, mixed, loop or other"
end

p [RUBY_DESCRIPTION, ARGV.first, result, ZjitSites.gate(stats)]
p stats.select { |k, _| k.match?(/ivar|instancevariable|dynamic_send_count|side_exit_count|send_polymorphic_fallback|shifted@|<<@/) }
