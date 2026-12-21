# frozen_string_literal: true

require_relative "rank"

def dispatch(sym, both)
  send(sym); send(sym) if both
  send(sym)
end

def increment(value) = value + 1
def wrapper(value) = increment(value)

def exercise(n)
  n.times do |i|
    dispatch(:class, i.even?)
    wrapper(1)
  end
end

jit = RubyVM::ZJIT
exercise(5000)
ZjitSites.gate(jit.stats)
[11, 6].each do |n|
  jit.reset_stats!
  exercise(n)
  7.times { wrapper((1 << 62) - 1) }
  stats = jit.stats
  ZjitSites.gate(stats)
  counts = stats.reject { |_, v| v == 0 }.merge(stats.slice(*ZjitSites::TOTALS)).transform_keys(&:to_s)
  ZjitSites.check(counts)
  sites = counts.select { |key, _| key.start_with?("site:send_fallback_send_not_optimized_method_type_optimized:dispatch@") }
  raise sites.inspect unless sites.size == 3 && sites.values.sort == [(n + 1) / 2, n, n]
  lines = sites.keys.map { _1[/:([0-9]+)\+\d+\z/, 1].to_i }.sort
  first = method(:dispatch).source_location[1] + 1
  raise lines.inspect unless lines == [first, first, first + 1]
  raise unless counts.fetch("site:exit_fixnum_add_overflow:increment@#{__FILE__}:#{method(:increment).source_location[1]}+3") == 7
  puts sites
end
