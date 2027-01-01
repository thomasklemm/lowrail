# frozen_string_literal: true

# Time#advance on Rails main against the branch, in one process: class, exact value, zone, or the error raised.
#   ruby probe.rb BASE_TREE BRANCH_TREE [RANDOM_CASES]
base, branch, cases = ARGV
gem "bigdecimal", ENV["BD"] if ENV["BD"]
$:.unshift "#{branch}/activesupport/lib"
require "active_support/all"
body = File.read("#{base}/activesupport/lib/active_support/core_ext/time/calculations.rb", encoding: "UTF-8")[/^  def advance\(options\)$.*?^  end$/m]
Time.class_eval(body.sub("def advance", "def advance_on_main"))
raise "same code" if body == File.read("#{branch}/activesupport/lib/active_support/core_ext/time/calculations.rb", encoding: "UTF-8")[/^  def advance\(options\)$.*?^  end$/m]

describe = ->(t) { Time === t && !t.is_a?(ActiveSupport::TimeWithZone) ? [t.class, t.to_r, t.utc?, t.zone, t.utc_offset, t.subsec, t.year, t.month, t.day, t.hour, t.min, t.sec, t.wday, t.yday, t.frozen?, t.inspect] : t }
run = lambda do |method, time, options|
  given = options.dup
  result = describe.(time.public_send(method, options))
  raise "options changed" unless options.eql?(given)
  result
rescue => e
  [e.class, e.message.gsub("advance_on_main", "advance")]
end
@seen = Hash.new(0)
@bad = []
check = lambda do |group, time, options|
  @seen[group] += 1
  old, new = run.(:advance_on_main, time, options), run.(:advance, time, options)
  @seen["#{group}, raised"] += 1 if old.is_a?(Array) && old[0].is_a?(Class) && old[0] <= Exception
  @bad << [group, time.inspect, options, old, new] unless old.eql?(new) || old == new && old.map(&:class) == new.map(&:class)
end

subclass = Class.new(Time)
Time.zone = "Eastern Time (US & Canada)"
times = {
  "before a leap second" => Time.utc(2016, 12, 31, 12), "last second before one" => Time.utc(2016, 12, 31, 23, 59, 59), "leap second" => Time.utc(2016, 12, 31, 23, 59, 60), "after one" => Time.utc(2017, 1, 1),
  "whole second" => Time.utc(2026, 1, 31, 12, 30, 15), "microseconds" => Time.utc(2026, 1, 31, 12, 30, 15, 123_456),
  "nanoseconds" => Time.at(1_798_837_200, 123_456_789, :nsec).utc, "below a nanosecond" => Time.utc(2026, 1, 31, 1, 2, 3 + Rational(1_234_567_890_123, 10**13)),
  "from a float" => Time.at(1_798_837_200.1).utc, "before 1970" => Time.utc(1965, 3, 1, 0, 0, 0, 999_999.999r), "below a nanosecond, before 1970" => Time.utc(1965, 3, 1, 0, 0, Rational(1, 10**12)),
  "1582" => Time.utc(1582, 10, 15, 1, 2, 3), "1582 Julian side" => Time.utc(1582, 10, 4, 1, 2, 3), "year 1" => Time.utc(1, 1, 1), "year 0" => Time.utc(0, 2, 28), "year -500" => Time.utc(-500, 2, 28, 5), "year 30000" => Time.utc(30_000, 2, 28, 5),
  "leap day" => Time.utc(2024, 2, 29, 23, 59, 59), "year end" => Time.utc(2026, 12, 31, 23, 59, 59, 999_999),
  "subclass" => subclass.at(1_798_837_200.25).utc, "frozen" => Time.utc(2026, 5, 5, 5, 5, 5, 5).freeze, "in: UTC" => Time.new(2026, 1, 1, in: "UTC"), "in: Z" => Time.new(2026, 1, 1, in: "Z"), "in: -00:00" => Time.new(2026, 1, 1, in: "-00:00"),
  "+00:00, not UTC" => Time.new(2026, 1, 1, in: "+00:00"), "+05:30" => Time.new(2026, 1, 1, 1, 1, 1.5r, in: "+05:30"), "local" => Time.local(2026, 3, 8, 1, 30), "zone object" => Time.new(2026, 3, 7, 2, 30, in: Time.zone.tzinfo),
  "TimeWithZone's time" => Time.zone.local(2026, 3, 7, 2, 30).time, "getgm" => Time.local(2026, 1, 1).getgm,
}
odd = [10**12, -10**15, 10**30, BigDecimal("7"), BigDecimal("Infinity"), BigDecimal("NaN"), BigDecimal("1234567.000000001"), 1, 0, -1, 30, -30, 365, -100_000, 10**7, 0.5, -0.5, 1.1, -2.7, 1e-9, 1e-12, 1.0, 7.0, 1r, 1/3r, -7/2r, BigDecimal("1"), BigDecimal("1.5"), BigDecimal("-0.25"), nil, false, "1", :a, [], Float::INFINITY, Float::NAN, 1.day, 2.hours, 1.5.days, Complex(1, 0)]
[nil, 1, 4, 8].each do |limit|
  BigDecimal.save_limit do
    BigDecimal.limit(limit) if limit
    times.each { |name, time| odd.each { |v| check.("BigDecimal.limit", time, { days: v }); check.("BigDecimal.limit", time, { weeks: v, days: 2 }) } }
  end
end
times.each do |name, time|
  odd.each do |value|
    %i[days weeks hours minutes seconds months years].each do |unit|
      check.("#{unit} alone", time, { unit => value })
      check.("#{unit} with days", time, { days: 3, unit => value })
      check.("#{unit} with a zero month", time, { months: 0, unit => value })
      check.("#{unit} with nil years", time, { years: nil, months: nil, unit => value })
    end
  end
  [{}, { foo: 1 }, { "days" => 1 }, { days: 1, weeks: 1 }.freeze, { days: 1 }.with_indifferent_access, Hash.new(4), { weeks: 0.5, days: 0.5, hours: 1.5, minutes: 1, seconds: 1e-3 }].each { check.("whole Hashes", time, _1) }
end
random = Random.new(61)
value = -> { [-> { random.rand(-400..400) }, -> { random.rand(-50.0..50.0) }, -> { Rational(random.rand(-900..900), random.rand(1..90)) }, -> { BigDecimal(random.rand(-50.0..50.0).round(6).to_s) }].sample(random:).call }
Integer(cases || 300_000).times do
  seconds = random.rand(-70_000_000_000..200_000_000_000)
  time = [-> { Time.at(seconds).utc }, -> { Time.at(seconds, random.rand(10**9), :nsec).utc }, -> { Time.at(seconds + random.rand).utc }, -> { Time.at(Rational(random.rand(10**15), random.rand(1..10**5))).utc }].sample(random:).call
  check.("random", time, %i[weeks days hours minutes seconds years months].sample(random.rand(1..4), random:).to_h { [_1, %i[years months].include?(_1) ? random.rand(-30..30) : value.call] })
end
@seen.sort.each { |k, n| puts "#{k}: #{n}" }
puts "#{@bad.size} differences"
@bad.group_by(&:first).each { |g, l| puts "#{g}: #{l.size}"; l.first(6).each { |x| puts "  #{x[1..].inspect[0, 420]}" } }
exit @bad.empty?
