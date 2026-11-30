# frozen_string_literal: true

# PostgreSQL::OID::DateTime#cast_value's shape: a method with `super`, defined in B and called on two subclasses of B
# (OID::Timestamp, OID::TimestampWithTimeZone); D overrides it and calls super, as TimestampWithTimeZone does, so
# B#cast_value is entered both directly and through super.
# ARGV: case (two|one), N. With CG=1 the N calls are bracketed for Callgrind; otherwise ZJIT exits are printed.
class A
  def cast(value) = (cast_value(value) unless value.nil?)
  def cast_value(v) = v
end
class B < A
  def cast_value(value)
    case value
    when "infinity" then ::Float::INFINITY
    else super
    end
  end
end
class C < B; end
class D < B
  def cast_value(value)
    time = super
    time
  end
end
class E < A; def cast_value(v) = v.to_s; end
# two: C and D alternate at A#cast's cast_value site (D enters B#cast_value through super); one: C only; three: C, D, E.
RECV = { "two" => [C.new, D.new], "one" => [C.new, C.new], "three" => [C.new, D.new, E.new, C.new] }.fetch(ARGV[0])
def run(n)
  i = 0
  while i < n
    RECV[i & (RECV.size - 1)].cast("2026-11-30 12:00:00")
    i += 1
  end
end
run(20_000)
n = Integer(ARGV[1] || 100_000)
if ENV["CG"]
  require "lowrail_callgrind"
  LowrailCallgrindBench.start(false)
  run(n)
  LowrailCallgrindBench.finish
else
  z = defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? && RubyVM::ZJIT.stats_enabled?
  RubyVM::ZJIT.reset_stats! if z
  run(n)
  RubyVM::ZJIT.stats.select { |k, v| v.is_a?(Integer) && v >= n / 10 && k.to_s.match?(/exit|fallback|compiled_iseq|invalidat/) }.each { printf "  %-40s %.3f/call\n", _1, _2.fdiv(n) } if z
end
